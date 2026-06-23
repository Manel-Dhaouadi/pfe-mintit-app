import {BindingScope, inject, injectable} from '@loopback/core';
import {Count, CountSchema, Filter, FilterExcludingWhere, repository, Where} from '@loopback/repository';
import {del, get, getModelSchemaRef, HttpErrors, param, patch, post, put, requestBody, response} from '@loopback/rest';
import * as fs from 'fs';
import * as path from 'path';
import {ORDERS} from '../data/mock-orders';
import {Product, ProductType} from '../models';
import {ProductRepository} from '../repositories';
import {LocationService} from '../services/location.service';
import {ProductInfoService} from '../services/ProductInfo.service';

// Interface for product data without Entity methods
interface ProductData {
  barcode: string;
  name: string;
  description?: string;
  stock?: number;
  type?: ProductType;
  locationCode?: string;
  coordinates?: {x: number; y: number};
  lastLocationUpdate?: Date;
  categoryId?: string;
  imageUrl?: string;
}

@injectable({scope: BindingScope.SINGLETON})
export class ProductController {
  constructor(
    @repository(ProductRepository) private productRepository: ProductRepository,
    @inject('services.LocationService') private locationService: LocationService,
    @inject('services.ProductInfoService') private productInfoService: ProductInfoService,
  ) {
    // Assurez-vous que les dossiers d'images existent
    this.ensureImageDirectoriesExist();
  }

  // S'assurer que les dossiers d'images existent
  private ensureImageDirectoriesExist() {
    const imageDir = path.join(__dirname, '../../public/images/products');
    if (!fs.existsSync(imageDir)) {
      fs.mkdirSync(imageDir, {recursive: true});
    }
  }

  @post('/products')
  @response(201, {
    description: 'Product created',
    content: {'application/json': {schema: getModelSchemaRef(Product)}},
  })
  async create(
    @requestBody({
      content: {
        'application/json': {schema: getModelSchemaRef(Product, {title: 'NewProduct', exclude: ['id']})},
      },
    })
    product: ProductData,
  ): Promise<Product> {
    return this.productRepository.create(product);
  }

  @get('/products/count')
  @response(200, {
    description: 'Product count',
    content: {'application/json': {schema: CountSchema}},
  })
  async count(@param.where(Product) where?: Where<Product>): Promise<Count> {
    return this.productRepository.count(where);
  }

  @get('/products')
  @response(200, {
    description: 'Array of products',
    content: {
      'application/json': {
        schema: {type: 'array', items: getModelSchemaRef(Product, {includeRelations: true})},
      },
    },
  })
  async find(@param.filter(Product) filter?: Filter<Product>): Promise<Product[]> {
    return this.productRepository.find(filter);
  }

  @get('/products/{id}')
  @response(200, {
    description: 'Product by ID',
    content: {'application/json': {schema: getModelSchemaRef(Product, {includeRelations: true})}},
  })
  async findById(
    @param.path.string('id') id: string,
    @param.filter(Product, {exclude: 'where'}) filter?: FilterExcludingWhere<Product>,
  ): Promise<Product> {
    try {
      return await this.productRepository.findById(id, filter);
    } catch {
      throw new HttpErrors.NotFound(`Produit avec ID ${id} non trouvé`);
    }
  }

  @get('/products/barcode/{barcode}')
  @response(200, {
    description: 'Product by barcode with order information',
    content: {'application/json': {schema: {type: 'object'}}},
  })
  async findByBarcode(@param.path.string('barcode') barcode: string): Promise<any> {
    console.log(`=== DÉBUT SCAN PRODUIT ${barcode} ===`);
    console.log(`Recherche du produit avec code-barres: ${barcode}`);

    try {
      // 1. Trouver le produit dans la base de données
      console.log('Connexion à la base de données active:', this.productRepository.dataSource.connected);
      const products = await this.productRepository.find({where: {barcode}, limit: 1});
      console.log('Résultat de la requête MongoDB:', JSON.stringify(products));

      if (!products || products.length === 0) {
        console.log(`Aucun produit trouvé dans la base de données avec le code-barres ${barcode}`);

        // Si le produit n'est pas trouvé dans la base, essayons de le créer à partir des infos OpenFoodFacts
        try {
          const productInfo = await this.productInfoService.getProductInfoByBarcode(barcode);
          console.log('Info produit récupérée depuis OpenFoodFacts:', productInfo);

          const newProduct = await this.productRepository.create({
            barcode,
            name: productInfo.name || `Produit #${barcode}`,
            description: 'Produit ajouté lors du scan',
            stock: 0,
            type: ProductType.Solid,
            imageUrl: productInfo.imageUrl || '',
          });

          console.log('Nouveau produit créé:', newProduct);

          // Continuer le processus avec le nouveau produit
          products.push(newProduct);
        } catch (infoError) {
          console.error('Erreur lors de la recherche d\'infos produit:', infoError);
        }

        // Si toujours pas de produit, retourner not found
        if (products.length === 0) {
          return {found: false};
        }
      }

      const product = products[0];
      console.log(`Produit trouvé dans la base de données: ${product.name}`);

      // 2. Chercher dans les commandes pour trouver les quantités
      let orderInfo = null;
      let orderProduct = null;

      // Parcourir les commandes pour trouver le produit avec ce code-barres
      for (const order of ORDERS) {
        const matchingProduct = order.products.find(p => p.barcode === barcode && !p.isPicked);
        if (matchingProduct) {
          orderInfo = {
            order_id: order.order_id,
          };
          orderProduct = matchingProduct;
          console.log(`Produit trouvé dans la commande ${order.order_id} avec quantité ${matchingProduct.quantity}`);
          break;
        }
      }

      // 3. Combiner les informations
      const result = {
        found: true,
        product: {
          ...product,
          // Si on trouve une quantité dans les commandes, on l'utilise
          quantity: orderProduct ? orderProduct.quantity : 1,
          // Ajouter isPicked si trouvé dans les commandes
          isPicked: orderProduct ? orderProduct.isPicked : false,
          // Ajouter l'id du produit dans la commande
          order_product_id: orderProduct ? orderProduct.id : null,
        },
        order_info: orderInfo
      };

      console.log('Résultat final:', JSON.stringify(result));
      console.log(`=== FIN SCAN PRODUIT ${barcode} ===`);
      return result;
    } catch (error) {
      console.error('Erreur lors de la recherche du produit:', error);
      console.log(`=== FIN SCAN PRODUIT AVEC ERREUR ${barcode} ===`);
      return {
        found: false,
        error: error.message
      };
    }
  }

  @get('/products/info/{barcode}')
  @response(200, {
    description: 'Product info by barcode',
    content: {'application/json': {schema: {type: 'object'}}},
  })
  async getProductInfoByBarcode(
    @param.path.string('barcode') barcode: string,
  ): Promise<Record<string, string>> {
    try {
      return await this.productInfoService.getProductInfoByBarcode(barcode);
    } catch (error) {
      console.error(`Error fetching product info for barcode ${barcode}:`, error);
      return this.productInfoService.getDefaultProductInfo();
    }
  }

  @patch('/products/{id}')
  @response(204, {description: 'Product updated'})
  async updateById(
    @param.path.string('id') id: string,
    @requestBody({
      content: {'application/json': {schema: getModelSchemaRef(Product, {partial: true})}},
    })
    product: Partial<Product>,
  ): Promise<void> {
    await this.productRepository.updateById(id, product);
  }

  @put('/products/{id}')
  @response(204, {description: 'Product replaced'})
  async replaceById(
    @param.path.string('id') id: string,
    @requestBody() product: Product,
  ): Promise<void> {
    await this.productRepository.replaceById(id, product);
  }

  @put('/products/location')
  @response(200, {
    description: 'Update product location by barcode',
    content: {'application/json': {schema: {type: 'object'}}},
  })
  async updateLocationByBarcode(
    @requestBody({
      content: {
        'application/json': {
          schema: {
            type: 'object',
            required: ['barcode', 'locationCode'],
            properties: {
              barcode: {type: 'string'},
              locationCode: {type: 'string'},
              type: {type: 'string', enum: Object.values(ProductType)},
              skipValidation: {type: 'boolean', default: false},
            },
          },
        },
      },
    })
    data: {barcode: string; locationCode: string; type?: ProductType; skipValidation?: boolean},
  ): Promise<{success: boolean; message: string}> {
    const {barcode, locationCode, type, skipValidation = false} = data;

    if (!this.locationService.isValidLocationCode(locationCode)) {
      return {success: false, message: `Code d'emplacement invalide: ${locationCode}`};
    }

    const products = await this.productRepository.find({where: {barcode}, limit: 1});
    let product: Product;
    let isNewProduct = false;

    if (!products.length) {
      // Si le produit n'existe pas, rechercher les informations du produit
      let productInfo: Record<string, string>;
      try {
        productInfo = await this.productInfoService.getProductInfoByBarcode(barcode);
      } catch (error) {
        console.error('Erreur lors de la recherche d\'informations produit:', error);
        productInfo = this.productInfoService.getDefaultProductInfo();
      }

      product = await this.productRepository.create({
        barcode,
        name: productInfo.name || `Produit #${barcode}`,
        description: 'Produit ajouté via le scanner',
        stock: 0,
        type: type || ProductType.Solid,
        locationCode,
        coordinates: this.locationService.locationToCoordinates(locationCode),
        lastLocationUpdate: new Date(),
        imageUrl: productInfo.imageUrl || '',
      });
      isNewProduct = true;
    } else {
      product = products[0];
      const updateData: Partial<Product> = {
        locationCode,
        coordinates: this.locationService.locationToCoordinates(locationCode),
        lastLocationUpdate: new Date(),
        ...(type && {type}),
      };

      if (!skipValidation) {
        const validation = this.locationService.isValidPlacementForProduct(locationCode, {
          type: type ?? product.type,
        });
        if (!validation.isValid) {
          return {success: false, message: validation.message || `Emplacement ${locationCode} non recommandé`};
        }
      }

      await this.productRepository.updateById(product.id, updateData);
    }

    return {
      success: true,
      message: isNewProduct
        ? `Nouveau produit créé avec code-barres ${barcode} à l'emplacement ${locationCode}`
        : `Emplacement du produit ${product.name} mis à jour vers ${locationCode}`,
    };
  }

  @get('/products/location/convert/{legacyCode}')
  @response(200, {
    description: 'Convert legacy location code',
    content: {'application/json': {schema: {type: 'object'}}},
  })
  async convertLocationCode(
    @param.path.string('legacyCode') legacyCode: string,
  ): Promise<{oldCode: string; newCode: string}> {
    const newCode = this.locationService.convertLegacyLocationCode(legacyCode);
    if (!newCode) {
      throw new HttpErrors.BadRequest(`Impossible de convertir le code: ${legacyCode}`);
    }
    return {oldCode: legacyCode, newCode};
  }

  @del('/products/{id}')
  @response(204, {description: 'Product deleted'})
  async deleteById(@param.path.string('id') id: string): Promise<void> {
    await this.productRepository.deleteById(id);
  }

  @put('/products/byBarcode/{barcode}')
  @response(200, {
    description: 'Update product by barcode',
    content: {'application/json': {schema: getModelSchemaRef(Product)}},
  })
  async updateByBarcode(
    @param.path.string('barcode') barcode: string,
    @requestBody() productData: Partial<ProductData>,
  ): Promise<Product> {
    const products = await this.productRepository.find({where: {barcode}, limit: 1});
    let product: Product;
    let isNewProduct = false;

    if (!products.length) {
      // Si le produit n'existe pas, rechercher les informations du produit
      let productInfo: Record<string, string>;
      try {
        productInfo = await this.productInfoService.getProductInfoByBarcode(barcode);
      } catch (error) {
        console.error('Erreur lors de la recherche d\'informations produit:', error);
        productInfo = this.productInfoService.getDefaultProductInfo();
      }

      product = await this.productRepository.create({
        barcode,
        name: productData.name || productInfo.name || `Produit #${barcode}`,
        description: productData.description || 'Produit ajouté via le scanner',
        stock: productData.stock || 0,
        type: productData.type || ProductType.Solid,
        locationCode: productData.locationCode,
        coordinates: productData.locationCode
          ? this.locationService.locationToCoordinates(productData.locationCode)
          : undefined,
        lastLocationUpdate: productData.locationCode ? new Date() : undefined,
        categoryId: productData.categoryId,
        imageUrl: productData.imageUrl || productInfo.imageUrl || '',
      });
      isNewProduct = true;
    } else {
      product = products[0];
      const updateData: Partial<Product> = {
        ...productData,
        coordinates: productData.locationCode
          ? this.locationService.locationToCoordinates(productData.locationCode)
          : undefined,
        lastLocationUpdate: productData.locationCode ? new Date() : undefined,
      };

      // Si aucune image n'est spécifiée mais qu'une image existe déjà, la conserver
      if (!updateData.imageUrl && !product.imageUrl) {
        try {
          const productInfo = await this.productInfoService.getProductInfoByBarcode(barcode);
          updateData.imageUrl = productInfo.imageUrl || '';
        } catch (error) {
          console.error('Erreur lors de la recherche d\'informations produit:', error);
        }
      }

      await this.productRepository.updateById(product.id, updateData);
      product = await this.productRepository.findById(product.id);
    }

    return product;
  }

  @get('/products/refresh-image/{id}')
  @response(200, {
    description: 'Refresh product image by ID',
    content: {'application/json': {schema: {type: 'object'}}},
  })
  async refreshProductImage(
    @param.path.string('id') id: string,
  ): Promise<{success: boolean; imageUrl?: string}> {
    try {
      const product = await this.productRepository.findById(id);

      // Rechercher une nouvelle image pour ce produit
      const productInfo = await this.productInfoService.getProductInfoByBarcode(product.barcode);
      const imageUrl = productInfo.imageUrl || '';

      if (!imageUrl) {
        return {success: false};
      }

      // Mettre à jour l'URL de l'image
      await this.productRepository.updateById(id, {imageUrl});

      return {success: true, imageUrl};
    } catch (error) {
      console.error('Erreur lors de la mise à jour de l\'image:', error);
      return {success: false};
    }
  }
}
