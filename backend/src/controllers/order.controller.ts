import {repository} from '@loopback/repository';
import {get, HttpErrors, param, put, requestBody} from '@loopback/rest';
import {ORDERS} from '../data/mock-orders';
import {OrderRepository} from '../repositories';

export class OrderController {
  constructor(
    @repository(OrderRepository)
    public orderRepository: OrderRepository,
  ) {
    console.log('Contrôleur des commandes initialisé');
  }

  @get('/orders', {
    responses: {
      '200': {
        description: 'Array of Orders',
        content: {
          'application/json': {
            schema: {
              type: 'object',
              properties: {
                orders: {type: 'array'},
                use_type_priority: {type: 'boolean'}
              }
            }
          }
        }
      }
    }
  })
  async getOrders(): Promise<{orders: any[], use_type_priority: boolean}> {
    console.log('Récupération des commandes depuis les données préchargées');
    return {
      orders: ORDERS,
      use_type_priority: true
    };
  }

  @get('/orders/unpicked-products', {
    responses: {
      '200': {
        description: 'Liste de tous les produits non ramassés',
        content: {
          'application/json': {
            schema: {
              type: 'array',
              items: {
                type: 'object'
              }
            }
          }
        }
      }
    }
  })
  async getUnpickedProducts(): Promise<any[]> {
    console.log('Récupération de tous les produits non ramassés');

    // Accumuler tous les produits non ramassés
    const unpickedProducts: any[] = [];

    for (const order of ORDERS) {
      for (const product of order.products) {
        if (!product.isPicked) {
          // Ajouter l'ID de commande au produit pour référence
          unpickedProducts.push({
            ...product,
            order_id: order.order_id
          });
        }
      }
    }

    console.log(`${unpickedProducts.length} produits non ramassés trouvés`);
    return unpickedProducts;
  }

  @put('/orders/{orderId}/products/{productId}', {
    responses: {
      '200': {
        description: 'Product updated successfully',
        content: {
          'application/json': {
            schema: {
              type: 'object',
              properties: {
                success: {type: 'boolean'}
              }
            }
          }
        }
      }
    }
  })
  async updateProductStatus(
    @param.path.string('orderId') orderId: string,
    @param.path.string('productId') productId: string,
    @requestBody() data: {isPicked: boolean}
  ): Promise<{success: boolean}> {
    console.log(`Mise à jour du produit ${productId} dans commande ${orderId}: ${data.isPicked}`);

    try {
      // Trouver la commande dans le tableau ORDERS
      const orderIndex = ORDERS.findIndex(o => o.order_id === orderId);
      if (orderIndex === -1) {
        throw new HttpErrors.NotFound(`Commande ${orderId} non trouvée`);
      }

      // Trouver le produit
      const productIndex = ORDERS[orderIndex].products.findIndex(p => p.id === productId);
      if (productIndex === -1) {
        throw new HttpErrors.NotFound(`Produit ${productId} non trouvé dans la commande ${orderId}`);
      }

      console.log(`Produit trouvé à l'index ${productIndex} dans la commande ${orderId}`);

      // Mettre à jour le produit
      ORDERS[orderIndex].products[productIndex].isPicked = data.isPicked;

      // Vérifier si tous les produits sont ramassés
      const allPicked = ORDERS[orderIndex].products.every(p => p.isPicked);
      if (allPicked) {
        ORDERS[orderIndex].isPicked = true;
      }

      return {success: true};
    } catch (error) {
      console.error('Erreur lors de la mise à jour du produit:', error);
      throw error;
    }
  }
}
