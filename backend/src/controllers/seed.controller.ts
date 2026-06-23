import {repository} from '@loopback/repository';
import {get, HttpErrors} from '@loopback/rest';
import {OrderRepository} from '../repositories';

export class SeedController {
  constructor(
    @repository(OrderRepository)
    private orderRepository: OrderRepository,
  ) { }

  @get('/seed/orders', {
    responses: {
      '200': {
        description: 'Seed orders data',
        content: {
          'application/json': {
            schema: {
              type: 'object',
              properties: {
                success: {type: 'boolean'},
                count: {type: 'number'},
              },
            },
          },
        },
      },
    },
  })
  async seedOrders(): Promise<{success: boolean; count: number}> {
    try {
      // Suppression des commandes existantes
      await this.orderRepository.deleteAll();

      // Création des nouvelles commandes
      const orders = [
        {
          order_id: 'order_001',
          products: [
            {
              id: '68100136559b3bd89c074a79',
              name: 'Lait',
              quantity: 2,
              type: 'liquid',
              isPicked: false,
              barcode: '3270190022466',
              locationCode: 'A-01-G3',
              imageUrl: 'https://images.openfoodfacts.org/images/products/327/019/002/2466/front_fr.248.400.jpg'
            },
            {
              id: '68102eb70668ca0f350ec873',
              name: 'Biscuit',
              quantity: 1,
              type: 'solid',
              isPicked: false,
              barcode: '3017760450454',
              locationCode: 'B-12-D1',
              imageUrl: 'https://images.openfoodfacts.org/images/products/301/776/045/0454/front_fr.286.400.jpg'
            },
            {
              id: '681056071e916624fc26a7c9',
              name: 'Assiette',
              quantity: 3,
              type: 'fragile',
              isPicked: false,
              barcode: '3020120231508',
              locationCode: 'C-05-G2',
              imageUrl: ''
            },
            {
              id: '6814cd7709e0b0398c2cb8df',
              name: 'Yaghourt',
              quantity: 1,
              type: 'liquid',
              isPicked: false,
              barcode: '3033490004521',
              locationCode: 'A-02-D4',
              imageUrl: 'https://images.openfoodfacts.org/images/products/303/349/000/4521/front_fr.283.400.jpg'
            }
          ],
          isPicked: false
        },
        {
          order_id: 'order_002',
          products: [
            {
              id: '681056071e916624fc26a7c9',
              name: 'Assiette',
              quantity: 3,
              type: 'fragile',
              isPicked: false,
              barcode: '3020120231508',
              locationCode: 'C-05-G2',
              imageUrl: ''
            },
            {
              id: '6814cd7709e0b0398c2cb8df',
              name: 'Yaghourt',
              quantity: 1,
              type: 'liquid',
              isPicked: false,
              barcode: '3033490004521',
              locationCode: 'A-02-D4',
              imageUrl: 'https://images.openfoodfacts.org/images/products/303/349/000/4521/front_fr.283.400.jpg'
            }
          ],
          isPicked: false
        },
        {
          order_id: 'order_003',
          products: [
            {
              id: '68113fcb0375373a3cacb8b6',
              name: 'Gaufrette',
              quantity: 2,
              type: 'solid',
              isPicked: false,
              barcode: '3178530410143',
              locationCode: 'B-08-G1',
              imageUrl: 'https://images.openfoodfacts.org/images/products/317/853/041/0143/front_fr.266.400.jpg'
            },
            {
              id: '68100136559b3bd89c074a79',
              name: 'Lait',
              quantity: 1,
              type: 'liquid',
              isPicked: false,
              barcode: '3270190022466',
              locationCode: 'A-01-G3',
              imageUrl: 'https://images.openfoodfacts.org/images/products/327/019/002/2466/front_fr.248.400.jpg'
            }
          ],
          isPicked: false
        },
        {
          order_id: 'order_004',
          products: [
            {
              id: '68102eb70668ca0f350ec873',
              name: 'Biscuit',
              quantity: 2,
              type: 'solid',
              isPicked: false,
              barcode: '3017760450454',
              locationCode: 'B-12-D1',
              imageUrl: 'https://images.openfoodfacts.org/images/products/301/776/045/0454/front_fr.286.400.jpg'
            },
            {
              id: '6814cd7709e0b0398c2cb8df',
              name: 'Yaghourt',
              quantity: 2,
              type: 'liquid',
              isPicked: false,
              barcode: '3033490004521',
              locationCode: 'A-02-D4',
              imageUrl: 'https://images.openfoodfacts.org/images/products/303/349/000/4521/front_fr.283.400.jpg'
            }
          ],
          isPicked: false
        },
        {
          order_id: 'order_005',
          products: [
            {
              id: '681056071e916624fc26a7c9',
              name: 'Assiette',
              quantity: 1,
              type: 'fragile',
              isPicked: false,
              barcode: '3020120231508',
              locationCode: 'C-05-G2',
              imageUrl: ''
            },
            {
              id: '68113fcb0375373a3cacb8b6',
              name: 'Gaufrette',
              quantity: 3,
              type: 'solid',
              isPicked: false,
              barcode: '3178530410143',
              locationCode: 'B-08-G1',
              imageUrl: 'https://images.openfoodfacts.org/images/products/317/853/041/0143/front_fr.266.400.jpg'
            },
            {
              id: '68100136559b3bd89c074a79',
              name: 'Lait',
              quantity: 2,
              type: 'liquid',
              isPicked: false,
              barcode: '3270190022466',
              locationCode: 'A-01-G3',
              imageUrl: 'https://images.openfoodfacts.org/images/products/327/019/002/2466/front_fr.248.400.jpg'
            }
          ],
          isPicked: false
        }
      ];

      // Insertion dans la base de données
      await this.orderRepository.createAll(orders);

      return {
        success: true,
        count: orders.length,
      };
    } catch (error) {
      console.error('Error seeding orders:', error);
      throw new HttpErrors.InternalServerError(
        `Error seeding orders: ${error.message}`,
      );
    }
  }
}
