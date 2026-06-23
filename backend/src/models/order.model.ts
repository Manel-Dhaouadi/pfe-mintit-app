import {Entity, model, property} from '@loopback/repository';

@model({
  settings: {
    strict: false,
    plural: 'orders',
    mongodb: {collection: 'orders'},
    idInjection: false
  }
})
export class Order extends Entity {
  @property({
    type: 'string',
    id: true,
    generated: false,
    required: true,
  })
  order_id: string;

  @property({
    type: 'array',
    itemType: 'object',
    required: true,
  })
  products: {
    id: string;
    name: string;
    quantity: number;
    type: string;
    isPicked: boolean;
    barcode: string;
    locationCode: string;
    imageUrl: string;
  }[];

  @property({
    type: 'boolean',
    default: false,
  })
  isPicked: boolean;

  constructor(data?: Partial<Order>) {
    super(data);
  }
}

export interface OrderRelations {
  // describe navigational properties here
}

export type OrderWithRelations = Order & OrderRelations;
