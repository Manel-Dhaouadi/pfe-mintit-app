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
  param,
  patch,
  post,
  put,
  requestBody,
  response,
} from '@loopback/rest';
import {OrderSort} from '../models';
import {OrderSortRepository} from '../repositories';

export class OrderSortController {
  constructor(
    @repository(OrderSortRepository)
    public orderSortRepository: OrderSortRepository,
  ) { }

  @post('/order-sorts')
  @response(200, {
    description: 'OrderSort model instance',
    content: {'application/json': {schema: getModelSchemaRef(OrderSort)}},
  })
  async create(
    @requestBody({
      content: {
        'application/json': {
          schema: getModelSchemaRef(OrderSort, {
            title: 'NewOrderSort',
            exclude: ['id'],
          }),
        },
      },
    })
    orderSort: Omit<OrderSort, 'id'>,
  ): Promise<OrderSort> {
    return this.orderSortRepository.create(orderSort);
  }

  @post('/order-sorts/batch')
  @response(200, {
    description: 'OrderSort model instances batch create',
    content: {'application/json': {schema: {type: 'array', items: getModelSchemaRef(OrderSort)}}},
  })
  async createBatch(
    @requestBody({
      content: {
        'application/json': {
          schema: {
            type: 'array',
            items: getModelSchemaRef(OrderSort, {exclude: ['id']}),
          },
        },
      },
    })
    orderSorts: Omit<OrderSort, 'id'>[],
  ): Promise<OrderSort[]> {
    return this.orderSortRepository.createAll(orderSorts);
  }

  @get('/order-sorts/count')
  @response(200, {
    description: 'OrderSort model count',
    content: {'application/json': {schema: CountSchema}},
  })
  async count(
    @param.where(OrderSort) where?: Where<OrderSort>,
  ): Promise<Count> {
    return this.orderSortRepository.count(where);
  }

  @get('/order-sorts')
  @response(200, {
    description: 'Array of OrderSort model instances',
    content: {
      'application/json': {
        schema: {
          type: 'array',
          items: getModelSchemaRef(OrderSort, {includeRelations: true}),
        },
      },
    },
  })
  async find(
    @param.filter(OrderSort) filter?: Filter<OrderSort>,
  ): Promise<OrderSort[]> {
    return this.orderSortRepository.find(filter);
  }

  // Correction de l'erreur de param.query.array
  @get('/order-sorts/by-pick-item-ids')
  @response(200, {
    description: 'Find OrderSort instances by pick item IDs',
    content: {
      'application/json': {
        schema: {
          type: 'array',
          items: getModelSchemaRef(OrderSort),
        },
      },
    },
  })
  async findByPickItemIds(
    @param.query.string('ids') ids: string,
  ): Promise<OrderSort[]> {
    // Convertir la chaîne en tableau d'IDs
    const pickItemIds = ids.split(',');
    return this.orderSortRepository.findByPickItemIds(pickItemIds);
  }

  @get('/order-sorts/grouped-by-product')
  @response(200, {
    description: 'OrderSort instances grouped by product name',
    content: {
      'application/json': {
        schema: {
          type: 'object',
        },
      },
    },
  })
  async findGroupedByProduct(): Promise<{[productName: string]: {[orderId: string]: number}}> {
    return this.orderSortRepository.findGroupedByProductName();
  }

  @patch('/order-sorts')
  @response(200, {
    description: 'OrderSort PATCH success count',
    content: {'application/json': {schema: CountSchema}},
  })
  async updateAll(
    @requestBody({
      content: {
        'application/json': {
          schema: getModelSchemaRef(OrderSort, {partial: true}),
        },
      },
    })
    orderSort: Partial<OrderSort>,
    @param.where(OrderSort) where?: Where<OrderSort>,
  ): Promise<Count> {
    return this.orderSortRepository.updateAll(orderSort, where);
  }

  @get('/order-sorts/{id}')
  @response(200, {
    description: 'OrderSort model instance',
    content: {
      'application/json': {
        schema: getModelSchemaRef(OrderSort, {includeRelations: true}),
      },
    },
  })
  async findById(
    @param.path.string('id') id: string,
    @param.filter(OrderSort, {exclude: 'where'}) filter?: FilterExcludingWhere<OrderSort>
  ): Promise<OrderSort> {
    return this.orderSortRepository.findById(id, filter);
  }

  @patch('/order-sorts/{id}')
  @response(204, {
    description: 'OrderSort PATCH success',
  })
  async updateById(
    @param.path.string('id') id: string,
    @requestBody({
      content: {
        'application/json': {
          schema: getModelSchemaRef(OrderSort, {partial: true}),
        },
      },
    })
    orderSort: Partial<OrderSort>,
  ): Promise<void> {
    await this.orderSortRepository.updateById(id, orderSort);
  }

  @put('/order-sorts/{id}')
  @response(204, {
    description: 'OrderSort PUT success',
  })
  async replaceById(
    @param.path.string('id') id: string,
    @requestBody() orderSort: OrderSort,
  ): Promise<void> {
    await this.orderSortRepository.replaceById(id, orderSort);
  }

  @del('/order-sorts/{id}')
  @response(204, {
    description: 'OrderSort DELETE success',
  })
  async deleteById(@param.path.string('id') id: string): Promise<void> {
    await this.orderSortRepository.deleteById(id);
  }

  @post('/order-sorts/complete-by-pick-items')
  @response(204, {
    description: 'Mark OrderSort instances as completed by pick item IDs',
  })
  async completeByPickItemIds(
    @requestBody({
      content: {
        'application/json': {
          schema: {
            type: 'object',
            properties: {
              pickItemIds: {
                type: 'array',
                items: {
                  type: 'string',
                },
              },
            },
            required: ['pickItemIds'],
          },
        },
      },
    })
    data: {pickItemIds: string[]},
  ): Promise<void> {
    await this.orderSortRepository.markAsCompleted(data.pickItemIds);
  }

  @del('/order-sorts/by-pick-items')
  @response(204, {
    description: 'Delete OrderSort instances by pick item IDs',
  })
  async deleteByPickItemIds(
    @requestBody({
      content: {
        'application/json': {
          schema: {
            type: 'object',
            properties: {
              pickItemIds: {
                type: 'array',
                items: {
                  type: 'string',
                },
              },
            },
            required: ['pickItemIds'],
          },
        },
      },
    })
    data: {pickItemIds: string[]},
  ): Promise<Count> {
    return this.orderSortRepository.deleteAll({
      pickItemId: {inq: data.pickItemIds},
    });
  }
}
