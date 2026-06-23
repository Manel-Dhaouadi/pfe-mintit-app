import {Entity, model, property} from '@loopback/repository';

@model()
export class Pointage extends Entity {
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
  employeeId: string;

  @property({
    type: 'string',
    required: true,
  })
  taskType: string; // 'PICKING' or 'SCANNING'

  @property({
    type: 'date',
    required: true,
  })
  startTime: Date;

  @property({
    type: 'date',
  })
  endTime?: Date;

  @property({
    type: 'number',
  })
  duration?: number; // In seconds

  constructor(data?: Partial<Pointage>) {
    super(data);
  }
}

export interface PointageRelations {
  // Define navigational properties if any
}

export type PointageWithRelations = Pointage & PointageRelations;
