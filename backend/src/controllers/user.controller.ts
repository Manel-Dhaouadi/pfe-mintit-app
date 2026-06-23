import {
  Count,
  CountSchema,
  Filter,
  FilterExcludingWhere,
  repository,
  Where,
} from '@loopback/repository';
import {
  del,
  get,
  getModelSchemaRef,
  HttpErrors,
  param,
  patch,
  post,
  requestBody,
  response,
} from '@loopback/rest';
import {compare, genSalt, hash} from 'bcryptjs';
import * as jwt from 'jsonwebtoken';
import {User} from '../models';
import {UserRepository} from '../repositories';

export class UserController {
  constructor(
    @repository(UserRepository)
    public userRepository: UserRepository,
  ) { }

  @post('/users/register')
  @response(201, {
    description: 'User model instance',
    content: {'application/json': {schema: getModelSchemaRef(User)}},
  })
  async register(
    @requestBody({
      content: {
        'application/json': {
          schema: getModelSchemaRef(User, {
            title: 'NewUser',
            exclude: ['id'],
          }),
        },
      },
    })
    user: Omit<User, 'id'>,
  ): Promise<User> {
    // Vérifier si l'email ou le matricule existe déjà
    const existingUser = await this.userRepository.findOne({
      where: {
        or: [{email: user.email}, {matricule: user.matricule}],
      },
    });
    if (existingUser) {
      throw new HttpErrors.Conflict('Email or matricule already exists');
    }

    // Hasher le mot de passe
    const salt = await genSalt();
    user.password = await hash(user.password, salt);

    // Utiliser le rôle fourni si valide, sinon définir un rôle par défaut
    user.role = user.role || 'employé';

    return this.userRepository.create(user);
  }

  @post('/users/login')
  @response(200, {
    description: 'Token',
    content: {
      'application/json': {
        schema: {
          type: 'object',
          properties: {
            token: {type: 'string'},
            user: getModelSchemaRef(User, {exclude: ['password']}),
          },
        },
      },
    },
  })
  async login(
    @requestBody({
      content: {
        'application/json': {
          schema: {
            type: 'object',
            required: ['identifier', 'password'],
            properties: {
              identifier: {type: 'string'},
              password: {type: 'string', minLength: 6},
            },
          },
        },
      },
    })
    credentials: {
      identifier: string;
      password: string;
    },
  ): Promise<{token: string; user: object}> {
    console.log('Tentative de connexion pour identifiant :', credentials.identifier);

    try {
      // Rechercher l'utilisateur par email ou matricule
      const user = await this.userRepository.findOne({
        where: {
          or: [{email: credentials.identifier}, {matricule: credentials.identifier}],
        },
      });

      console.log('Utilisateur trouvé :', user ? 'Oui' : 'Non');
      if (user) {
        console.log('Email :', user.email);
        console.log('Matricule :', user.matricule);
        console.log('Role :', user.role);
        console.log('ID :', user.id);
        console.log('Début du hash du mot de passe :', user.password.substring(0, 10) + '...');
      }

      if (!user) {
        console.log('Utilisateur non trouvé pour l\'identifiant :', credentials.identifier);
        throw new HttpErrors.Unauthorized('Invalid identifier or password');
      }

      // Vérifier le mot de passe
      console.log('Vérification du mot de passe...');
      const isPasswordValid = await compare(credentials.password, user.password);
      console.log('Mot de passe valide :', isPasswordValid ? 'Oui' : 'Non');

      if (!isPasswordValid) {
        console.log('Échec de la vérification du mot de passe');
        throw new HttpErrors.Unauthorized('Invalid identifier or password');
      }

      console.log('Authentification réussie, génération du token JWT');

      // Générer un token JWT
      const token = jwt.sign(
        {
          id: user.id,
          email: user.email,
          matricule: user.matricule,
          role: user.role,
        },
        process.env.JWT_SECRET || 'your-secret-key',
        {expiresIn: '24h'},
      );

      // Créer une copie de l'utilisateur sans le mot de passe
      const {password, ...userWithoutPassword} = user;

      console.log('Utilisateur connecté avec succès :', userWithoutPassword);

      return {
        token,
        user: userWithoutPassword,
      };
    } catch (error) {
      console.error('Erreur lors de la connexion :', error);
      throw error;
    }
  }

  @get('/users/count')
  @response(200, {
    description: 'User model count',
    content: {'application/json': {schema: CountSchema}},
  })
  async count(@param.where(User) where?: Where<User>): Promise<Count> {
    return this.userRepository.count(where);
  }

  @get('/users')
  @response(200, {
    description: 'Array of User model instances',
    content: {
      'application/json': {
        schema: {
          type: 'array',
          items: getModelSchemaRef(User, {includeRelations: true, exclude: ['password']}),
        },
      },
    },
  })
  async find(@param.filter(User) filter?: Filter<User>): Promise<Partial<User>[]> {
    const users = await this.userRepository.find(filter);
    return users.map(user => {
      const {password, ...userWithoutPassword} = user;
      return userWithoutPassword;
    });
  }

  @get('/users/{id}')
  @response(200, {
    description: 'User model instance',
    content: {
      'application/json': {
        schema: getModelSchemaRef(User, {includeRelations: true, exclude: ['password']}),
      },
    },
  })
  async findById(
    @param.path.string('id') id: string,
    @param.filter(User, {exclude: 'where'}) filter?: FilterExcludingWhere<User>,
  ): Promise<Partial<User>> {
    const user = await this.userRepository.findById(id, filter);
    const {password, ...userWithoutPassword} = user;
    return userWithoutPassword;
  }

  @patch('/users/{id}')
  @response(204, {
    description: 'User PATCH success',
  })
  async updateById(
    @param.path.string('id') id: string,
    @requestBody({
      content: {
        'application/json': {
          schema: getModelSchemaRef(User, {partial: true}),
        },
      },
    })
    user: Partial<User>,
  ): Promise<void> {
    // Si le mot de passe est mis à jour, le hasher
    if (user.password) {
      const salt = await genSalt();
      user.password = await hash(user.password, salt);
    }

    // Vérifier l'unicité de l'email ou du matricule si mis à jour
    if (user.email || user.matricule) {
      const existingUser = await this.userRepository.findOne({
        where: {
          or: [{email: user.email}, {matricule: user.matricule}],
          id: {neq: id}, // Exclure l'utilisateur actuel
        },
      });
      if (existingUser) {
        throw new HttpErrors.Conflict('Email or matricule already exists');
      }
    }

    await this.userRepository.updateById(id, user);
  }

  @del('/users/{id}')
  @response(204, {
    description: 'User DELETE success',
  })
  async deleteById(@param.path.string('id') id: string): Promise<void> {
    await this.userRepository.deleteById(id);
  }
}
