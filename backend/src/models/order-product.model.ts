import {Model, model, property} from '@loopback/repository';

@model()
export class OrderProduct extends Model {
  @property({
    type: 'string',
    required: true,
  })
  id: string;

  @property({
    type: 'string',
    required: true,
  })
  name: string;

  @property({
    type: 'number',
    required: true,
  })
  quantity: number;

  @property({
    type: 'string',
    required: true,
  })
  type: string;

  @property({
    type: 'boolean',
    default: false,
  })
  isPicked: boolean;

  @property({
    type: 'string',
    default: '',
  })
  locationCode: string;

  @property({
    type: 'string',
    default: '',
  })
  barcode: string;

  @property({
    type: 'string',
    default: '',
  })
  imageUrl: string;

  constructor(data?: Partial<OrderProduct>) {
    super(data);
  }
}
