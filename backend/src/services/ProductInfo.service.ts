import {BindingScope, injectable} from '@loopback/core';
import axios from 'axios';

@injectable({scope: BindingScope.SINGLETON})
export class ProductInfoService {
  // In-memory cache for product information
  private productCache: Map<string, Record<string, string>> = new Map();

  /**
   * Retrieves product information by barcode
   * @param barcode - Product barcode
   * @returns Object containing product details (name, brand, imageUrl, etc.)
   */
  async getProductInfoByBarcode(barcode: string): Promise<Record<string, string>> {
    // Check cache first
    if (this.productCache.has(barcode)) {
      console.log(`Cache hit for barcode ${barcode}`);
      return this.productCache.get(barcode)!;
    }

    try {
      // Search only on Open Food Facts
      const productInfo = await this.searchOpenFoodFacts(barcode);
      if (productInfo) {
        // Store in cache
        this.productCache.set(barcode, productInfo);
        console.log(`Product info cached for barcode ${barcode}`);
        return productInfo;
      }
      // Return default product info if not found
      console.warn(`No product info found for barcode ${barcode}, returning default`);
      const defaultInfo = this.getDefaultProductInfo();
      this.productCache.set(barcode, defaultInfo);
      return defaultInfo;
    } catch (error) {
      console.error(`Error fetching product info for barcode ${barcode}:`, error);
      // Return default product info on error
      const defaultInfo = this.getDefaultProductInfo();
      this.productCache.set(barcode, defaultInfo);
      return defaultInfo;
    }
  }

  /**
   * Searches for product information in the Open Food Facts database
   * @param barcode - Product barcode
   * @returns Object with product details or undefined if not found
   */
  private async searchOpenFoodFacts(barcode: string): Promise<Record<string, string> | undefined> {
    try {
      const response = await axios.get(
        `https://world.openfoodfacts.org/api/v0/product/${barcode}.json`,
        {timeout: 5000}
      );

      if (response.data.status === 1 && response.data.product) {
        const product = response.data.product;

        // Extract image URL in order of preference
        const imageUrl =
          product.image_front_url ||
          product.image_url ||
          product.image_front_small_url ||
          product.image_small_url ||
          '';

        // Extract product details
        const productInfo: Record<string, string> = {
          name: product.product_name || product.generic_name || 'Unknown Product',
          brand: product.brands || 'Unknown Brand',
          imageUrl: imageUrl,
          barcode: barcode,
          categories: product.categories || '',
          ingredients: product.ingredients_text || '',
          quantity: product.quantity || '',
          // Add more fields as needed
        };

        console.log(`Product info retrieved for barcode ${barcode}:`, productInfo);
        return productInfo;
      }
      console.warn(`No product found in Open Food Facts for barcode ${barcode}`);
      return undefined;
    } catch (error) {
      console.error(`Open Food Facts error for barcode ${barcode}:`, error);
      return undefined;
    }
  }

  /**
   * Generates default product information
   * @returns Default product info object
   */
  public getDefaultProductInfo(): Record<string, string> {
    return {
      name: 'Unknown Product',
      brand: 'Unknown Brand',
      imageUrl: '/images/products/default-product.jpg',
      barcode: '',
      categories: '',
      ingredients: '',
      quantity: '',
    };
  }
}
