import {belongsTo, Entity, model, property} from '@loopback/repository';
import {Order} from './order.model';
import {Product, ProductWithRelations} from './product.model';

@model({settings: {strict: true}})
export class OrderItem extends Entity {
  @property({
    type: 'string',
    id: true,
    generated: true,
  })
  id?: string;

  @property({
    type: 'number',
    required: true,
    default: 1,
  })
  quantity: number;

  @property({
    type: 'number',
    required: true,
    default: 0,
  })
  unitPrice: number;

  @property({
    type: 'number',
    required: true,
    default: 0,
  })
  totalPrice: number;

  @property({
    type: 'boolean',
    default: false,
  })
  isPicked: boolean;

  @property({
    type: 'number',
    default: 0,
  })
  pickedQuantity: number;

  @property({
    type: 'string',
  })
  note?: string;

  @belongsTo(() => Order)
  orderId: string;

  @belongsTo(() => Product)
  productId: string;

  // Propriété calculée pour conserver une référence au produit
  // Utilisation de JsonSchema pour ignorer la propriété à la place de skip()
  @property({
    type: 'object',
    jsonSchema: {
      hidden: true,
    },
  })
  product?: Product;

  constructor(data?: Partial<OrderItem>) {
    super(data);
  }
}

export interface OrderItemRelations {
  order?: Order;
  product?: ProductWithRelations;
}

export type OrderItemWithRelations = OrderItem & OrderItemRelations;
