import {repository} from '@loopback/repository';
import {get, HttpErrors, param, post, requestBody} from '@loopback/rest';
import {Pointage} from '../models/pointage.model';
import {PointageRepository} from '../repositories/pointage.repository';

export class PointageController {
  constructor(
    @repository(PointageRepository)
    public pointageRepository: PointageRepository,
  ) { }

  @post('/pointages', {
    responses: {
      '200': {
        description: 'Pointage model instance',
        content: {'application/json': {schema: {type: 'object'}}},
      },
    },
  })
  async create(@requestBody() pointage: Pointage): Promise<Pointage> {
    return this.pointageRepository.create(pointage);
  }

  @get('/pointages/{id}', {
    responses: {
      '200': {
        description: 'Pointage model instance',
        content: {'application/json': {schema: {type: 'object'}}},
      },
    },
  })
  async findById(@param.path.string('id') id: string): Promise<Pointage> {
    const pointage = await this.pointageRepository.findById(id);
    if (!pointage) {
      throw new HttpErrors.NotFound(`Pointage with ID ${id} not found`);
    }
    return pointage;
  }

  @post('/pointages/{id}/end', {
    responses: {
      '200': {
        description: 'Updated Pointage model instance',
        content: {'application/json': {schema: {type: 'object'}}},
      },
    },
  })
  async endPointage(
    @param.path.string('id') id: string,
    @requestBody() update: {endTime: string},
  ): Promise<Pointage> {
    const pointage = await this.pointageRepository.findById(id);
    if (!pointage) {
      throw new HttpErrors.NotFound(`Pointage with ID ${id} not found`);
    }
    pointage.endTime = new Date(update.endTime);
    pointage.duration = Math.floor(
      (pointage.endTime.getTime() - pointage.startTime.getTime()) / 1000,
    );
    await this.pointageRepository.updateById(id, pointage);
    return pointage;
  }
}
