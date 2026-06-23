import {inject} from '@loopback/core';
import {DefaultCrudRepository} from '@loopback/repository';
import {MongodbDataSource} from '../datasources';
import {OrderSort, OrderSortRelations} from '../models';

export class OrderSortRepository extends DefaultCrudRepository<
  OrderSort,
  typeof OrderSort.prototype.id,
  OrderSortRelations
> {
  constructor(
    @inject('datasources.mongo') dataSource: MongodbDataSource,
  ) {
    super(OrderSort, dataSource);
  }

  /**
   * Récupérer les triages de commandes par ID d'élément ramassé
   */
  async findByPickItemIds(pickItemIds: string[]): Promise<OrderSort[]> {
    return this.find({
      where: {
        pickItemId: {inq: pickItemIds},
      },
    });
  }

  /**
   * Récupérer les produits triés et regroupés par nom de produit
   */
  async findGroupedByProductName(): Promise<{[productName: string]: {[orderId: string]: number}}> {
    const allSorts = await this.find({
      where: {
        isCompleted: false,
      },
    });

    const result: {[productName: string]: {[orderId: string]: number}} = {};

    for (const sort of allSorts) {
      if (!result[sort.productName]) {
        result[sort.productName] = {};
      }

      if (!result[sort.productName][sort.orderId]) {
        result[sort.productName][sort.orderId] = 0;
      }

      result[sort.productName][sort.orderId] += sort.quantity;
    }

    return result;
  }

  /**
   * Marquer tous les tris comme complétés pour un ensemble d'ID d'éléments ramassés
   */
  async markAsCompleted(pickItemIds: string[]): Promise<void> {
    await this.updateAll(
      {isCompleted: true, updatedAt: new Date()},
      {pickItemId: {inq: pickItemIds}},
    );
  }
}
