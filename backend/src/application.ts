// src/application.ts
import {BootMixin} from '@loopback/boot';
import {ApplicationConfig, BindingScope} from '@loopback/core';
import {RepositoryMixin} from '@loopback/repository';
import {Request, Response, RestApplication} from '@loopback/rest';
import {RestExplorerBindings, RestExplorerComponent} from '@loopback/rest-explorer';
import {ServiceMixin} from '@loopback/service-proxy';
import * as fs from 'fs';
import path from 'path';
import {ChatController} from './controllers/chat.controller';
import {OrderController} from './controllers/order.controller';
import {PointageController} from './controllers/pointage.controller';
import {ProductController} from './controllers/product.controller';
import {UserController} from './controllers/user.controller';
import {MongodbDataSource} from './datasources';
import {ChatMessageRepository} from './repositories/chat-message.repository';
import {MySequence} from './sequence';
import {LocationService} from './services/location.service';
import {ProductInfoService} from './services/ProductInfo.service';

export {ApplicationConfig};

export class BackendApplication extends BootMixin(
  ServiceMixin(RepositoryMixin(RestApplication)),
) {
  constructor(options: ApplicationConfig = {}) {
    super(options);

    // Configure MongoDB datasource
    try {
      this.dataSource(MongodbDataSource, 'mongodb');
      console.log('Datasource "mongodb" configured successfully');
    } catch (error) {
      console.error('Failed to configure datasource "mongodb":', error);
      throw error;
    }

    // Register repository
    this.bind('repositories.ChatMessageRepository').toClass(ChatMessageRepository).inScope(BindingScope.SINGLETON);

    // Set up the custom sequence
    this.sequence(MySequence);

    // Register services
    this.bind('services.LocationService').toClass(LocationService);
    this.bind('services.ProductInfoService').toClass(ProductInfoService);

    // Register controllers
    this.controller(UserController);
    this.controller(PointageController);
    this.controller(ProductController);
    this.controller(OrderController);
    this.controller(ChatController);
    console.log('Controllers registered, including ChatController');

    // Create image directory if needed
    this.ensureImageDirectoryExists();

    // Set up default home page
    this.static('/', path.join(__dirname, '../public'));

    // Configure images
    this.static('/images', path.join(__dirname, '../public/images'));

    // Customize @loopback/rest-explorer configuration
    this.configure(RestExplorerBindings.COMPONENT).to({
      path: '/explorer',
    });
    this.component(RestExplorerComponent);

    // CORS middleware
    this.middleware(async (context: {request: Request; response: Response}, next) => {
      const {request, response} = context;

      response.setHeader('Access-Control-Allow-Origin', '*');
      response.setHeader(
        'Access-Control-Allow-Methods',
        'GET, POST, PUT, PATCH, DELETE, OPTIONS',
      );
      response.setHeader(
        'Access-Control-Allow-Headers',
        'Content-Type, Authorization',
      );

      if (request.method === 'OPTIONS') {
        response.status(200).end();
        return Promise.resolve();
      }

      return next();
    });

    this.projectRoot = __dirname;

    // Customize @loopback/boot Booter Conventions
    this.bootOptions = {
      controllers: {
        dirs: ['controllers'],
        extensions: ['.controller.js'],
        nested: true,
      },
    };
  }

  private ensureImageDirectoryExists(): void {
    const productsDir = path.join(__dirname, '../public/images/products');

    try {
      if (!fs.existsSync(productsDir)) {
        fs.mkdirSync(productsDir, {recursive: true});
        console.log('Image directory created:', productsDir);
      } else {
        console.log('Image directory already exists:', productsDir);
      }
    } catch (error) {
      console.error('Error creating image directory:', error);
      throw error;
    }
  }
}
