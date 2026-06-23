import {authenticate} from '@loopback/authentication';
import {inject} from '@loopback/core';
import {repository} from '@loopback/repository';
import {get, HttpErrors, param, patch, response} from '@loopback/rest';
import {SecurityBindings, UserProfile} from '@loopback/security';
import {ProductRepository} from '../repositories';

interface PickItem {
  id: string;
  productId: string;
  barcode: string;
  name: string;
  locationCode: string;
  quantity: number;
  imageUrl?: string;
  isPicked: boolean;
}

@authenticate('jwt')
export class OrderPickerController {
  constructor(
    @repository(ProductRepository)
    private productRepository: ProductRepository,
    @inject(SecurityBindings.USER, {optional: true})
    private currentUser: UserProfile,
  ) { }

  @get('/orders/pick-items')
  @response(200, {
    description: 'Get all products to pick from pending orders, aggregated by product',
    content: {
      'application/json': {
        schema: {
          type: 'array',
          items: {
            type: 'object',
            properties: {
              id: {type: 'string'},
              productId: {type: 'string'},
              barcode: {type: 'string'},
              name: {type: 'string'},
              locationCode: {type: 'string'},
              quantity: {type: 'number'},
              imageUrl: {type: 'string'},
              isPicked: {type: 'boolean'},
            },
          },
        },
      },
    },
  })
  async getPickItems(): Promise<PickItem[]> {
    try {
      // Version simplifiée pour le MVP initial
      const products = await this.productRepository.find();

      // Filtrer les produits sans code-barres ou emplacement
      const validProducts = products.filter(
        product => product.barcode && product.locationCode,
      );

      // Transformer les produits en éléments à ramasser
      const pickItems: PickItem[] = validProducts.map((product, index) => {
        // Générer une quantité basée sur l'index (1, 2, 3, 1, 2, 3, ...)
        const quantity = (index % 3) + 1;

        return {
          id: product.id ?? '',
          productId: product.id ?? '',
          barcode: product.barcode,
          name: product.name,
          locationCode: product.locationCode ?? '',
          quantity: quantity,
          imageUrl: product.imageUrl ?? '',
          isPicked: false,
        };
      });

      // Trier par nom de produit
      return pickItems.sort((a, b) => a.name.localeCompare(b.name));
    } catch (error) {
      console.error('Error getting pick items:', error);
      throw new HttpErrors.InternalServerError('Error retrieving pick items');
    }
  }

  @patch('/orders/pick-items/{productId}')
  @response(200, {
    description: 'Update the pick status of a product',
    content: {
      'application/json': {
        schema: {
          type: 'object',
          properties: {
            success: {type: 'boolean'},
            message: {type: 'string'},
          },
        },
      },
    },
  })
  async updatePickStatus(
    @param.path.string('productId') productId: string,
    @param.query.boolean('isPicked') isPicked: boolean,
  ): Promise<{success: boolean; message: string}> {
    try {
      // Pour le MVP initial, simuler une mise à jour réussie
      return {
        success: true,
        message: `Status updated to ${isPicked} for product ${productId}`,
      };
    } catch (error) {
      console.error('Error updating pick status:', error);
      throw new HttpErrors.InternalServerError(
        'Error updating product pick status',
      );
    }
  }
}
