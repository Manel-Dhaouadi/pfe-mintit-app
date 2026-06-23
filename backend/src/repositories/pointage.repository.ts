import {inject} from '@loopback/core';
import {DefaultCrudRepository} from '@loopback/repository';
import {MongodbDataSource} from '../datasources/mongodb.datasource';
import {Pointage, PointageRelations} from '../models/pointage.model';

export class PointageRepository extends DefaultCrudRepository<
  Pointage,
  typeof Pointage.prototype.id,
  PointageRelations
> {
  constructor(@inject('datasources.mongodb') dataSource: MongodbDataSource) {
    // Changé de 'datasources.db' à 'datasources.mongodb'
    super(Pointage, dataSource);
  }
}
