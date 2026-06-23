import {Entity, model, property} from '@loopback/repository';
import {MongodbDataSource} from '../datasources';

// Enum for product types
export enum ProductType {
  Liquid = 'liquid',
  Solid = 'solid',
  Fragile = 'fragile',
}

@model({settings: {strict: true}})
export class Product extends Entity {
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
  name: string;

  @property({
    type: 'string',
  })
  description?: string;

  @property({
    type: 'string',
    required: true,
    index: true,
  })
  barcode: string;

  @property({
    type: 'string',
  })
  imageUrl?: string;

  @property({
    type: 'string',
  })
  categoryId?: string;

  @property({
    type: 'number',
    default: 0,
  })
  stock?: number;

  @property({
    type: 'string',
    enum: Object.values(ProductType),
    default: ProductType.Solid,
  })
  type: ProductType;

  @property({
    type: 'string',
  })
  locationCode?: string;

  @property({
    type: 'object',
  })
  coordinates?: {x: number; y: number};

  @property({
    type: 'date',
  })
  lastLocationUpdate?: Date;

  constructor(data?: Partial<Product>) {
    super(data);
  }

  /**
   * Migrates the product schema to add the 'type' field and convert legacy location codes.
   * @param dataSource - MongoDB data source
   * @returns True if migration succeeds
   */
  static async migrateSchema(dataSource: MongodbDataSource): Promise<boolean> {
    console.log('Starting product migration...');

    const collection = dataSource.connector?.collection('Product');
    if (!collection) {
      throw new Error('Product collection not available');
    }

    // Step 1: Add 'type' field and initialize defaults
    const defaultUpdate = await collection.updateMany(
      {type: {$exists: false}},
      {
        $set: {
          type: ProductType.Solid,
          coordinates: {x: 0, y: 0},
          lastLocationUpdate: new Date(),
        },
      },
      {upsert: false}
    );
    console.log(`${defaultUpdate.modifiedCount} products updated with default values`);

    // Step 2: Classify fragile products
    const fragileUpdate = await collection.updateMany(
      {
        $or: [
          {name: {$regex: /verre|porcelaine|céramique|fragile|délicat/i}},
          {categoryId: {$regex: /fragile|verrerie|électronique/i}},
        ],
      },
      {$set: {type: ProductType.Fragile}}
    );
    console.log(`${fragileUpdate.modifiedCount} products classified as fragile`);

    // Step 3: Classify liquid products
    const liquidUpdate = await collection.updateMany(
      {
        $or: [
          {name: {$regex: /jus|lait|eau|huile|sauce|sirop|liquide/i}},
          {categoryId: {$regex: /boisson|liquide/i}},
        ],
      },
      {$set: {type: ProductType.Liquid}}
    );
    console.log(`${liquidUpdate.modifiedCount} products classified as liquid`);

    // Step 4: Convert legacy location codes
    const cursor = collection.find({locationCode: {$regex: /^[A-Z][0-9]-R[0-9]{2}-E[0-9]/}});
    let convertedCount = 0;

    for await (const product of cursor) {
      const newCode = Product.convertLegacyLocationCode(product.locationCode);
      if (newCode) {
        await collection.updateOne({_id: product._id}, {$set: {locationCode: newCode}});
        convertedCount++;
      }
    }
    console.log(`${convertedCount} location codes converted`);

    console.log('Product migration completed');
    return true;
  }

  /**
   * Converts a legacy location code to the new format.
   * @param legacyCode - Legacy location code
   * @returns New code or null if invalid
   */
  static convertLegacyLocationCode(legacyCode: string): string | null {
    try {
      const [cleanCode] = legacyCode.split(' ');
      const parts = cleanCode.split('-');
      if (parts.length !== 3) return null;

      const zone = parts[0][0].toUpperCase();
      const rayon = parts[1].match(/R(\d+)/)?.[1].padStart(2, '0') ?? '01';
      const etagere = parts[2].match(/E(\d+)/)?.[1] ?? '1';
      return `${zone}-${rayon}-G${etagere}`;
    } catch (error) {
      console.error(`Error converting code ${legacyCode}:`, error);
      return null;
    }
  }
}

export interface ProductRelations {
  // Define navigational relations if needed
}

export type ProductWithRelations = Product & ProductRelations;
