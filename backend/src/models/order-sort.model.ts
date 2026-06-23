import {Entity, model, property} from '@loopback/repository';

@model({
  settings: {
    indexes: {
      uniquePickOrder: {
        keys: {
          pickItemId: 1,
          orderId: 1,
        },
        options: {
          unique: true,
        },
      },
    },
  }
})
export class OrderSort extends Entity {
  @property({
    type: 'string',
    id: true,
    generated: true,
  })
  id?: string;

  @property({
    type: 'string',
    required: true,
  })
  pickItemId: string;

  @property({
    type: 'string',
    required: true,
  })
  orderId: string;

  @property({
    type: 'number',
    required: true,
    default: 1,
  })
  quantity: number;

  @property({
    type: 'string',
    required: true,
  })
  productName: string;

  @property({
    type: 'boolean',
    default: false,
  })
  isCompleted: boolean;

  @property({
    type: 'date',
    default: () => new Date(),
  })
  createdAt: Date;

  @property({
    type: 'date',
    default: () => new Date(),
  })
  updatedAt: Date;

  constructor(data?: Partial<OrderSort>) {
    super(data);
  }
}

export interface OrderSortRelations {
  // describe navigational properties here
}

export type OrderSortWithRelations = OrderSort & OrderSortRelations;
