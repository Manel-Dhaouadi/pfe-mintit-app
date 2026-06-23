import {BindingScope, injectable} from '@loopback/core';
import {ProductType} from '../models';

interface Coordinates {
  x: number;
  y: number;
}

interface ValidationResult {
  isValid: boolean;
  message?: string;
}

@injectable({scope: BindingScope.TRANSIENT})
export class LocationService {
  /**
   * Validates a location code format (e.g., A-01-G1).
   * @param locationCode - Location code
   * @returns True if valid, false otherwise
   */
  isValidLocationCode(locationCode: string): boolean {
    const regex = /^[A-Z]-\d{2}-[G|D]\d{1,2}$/;
    return regex.test(locationCode);
  }

  /**
   * Parses a location code into its components.
   * @param locationCode - Location code (e.g., A-01-G1)
   * @returns Object with zone, rayon, cote, and gondole
   */
  parseLocationCode(locationCode: string): {zone: string; rayon: string; cote: string; gondole: string} {
    if (!this.isValidLocationCode(locationCode)) {
      throw new Error(`Format d'emplacement invalide: ${locationCode}`);
    }

    const [zone, rayon, coteGondole] = locationCode.split('-');
    const cote = coteGondole[0];
    const gondole = coteGondole.slice(1);

    return {zone, rayon, cote, gondole};
  }

  /**
   * Converts a location code to X,Y coordinates for visualization.
   * @param locationCode - Location code (e.g., A-01-G1)
   * @returns Coordinates X,Y
   */
  locationToCoordinates(locationCode: string): Coordinates {
    if (!this.isValidLocationCode(locationCode)) {
      throw new Error(`Format d'emplacement invalide: ${locationCode}`);
    }

    const {zone, rayon, cote, gondole} = this.parseLocationCode(locationCode);

    let x = 0;
    if (zone === 'A') x = 10;
    else if (zone === 'B') x = 30;
    else if (zone === 'C') x = 50;
    else if (zone === 'D') x = 70;
    else if (zone === 'E') x = 90;
    else if (zone === 'F') x = 110;

    const y = parseInt(rayon) * 5;
    const gondoleNum = parseInt(gondole);

    x += cote === 'G' ? -gondoleNum * 1.5 : gondoleNum * 1.5;

    return {x, y};
  }

  /**
   * Validates if a location is suitable for a product based on its type.
   * @param locationCode - Location code
   * @param product - Object containing the product type
   * @returns Validation result
   */
  isValidPlacementForProduct(
    locationCode: string,
    product: {type: ProductType}
  ): ValidationResult {
    if (!this.isValidLocationCode(locationCode)) {
      return {isValid: false, message: `Format de code d'emplacement invalide: ${locationCode}`};
    }

    const {zone, gondole: gondoleStr} = this.parseLocationCode(locationCode);
    const gondole = parseInt(gondoleStr);

    switch (product.type) {
      case ProductType.Fragile:
        if (gondole > 2) {
          return {
            isValid: false,
            message: 'Les produits fragiles doivent être placés sur les gondoles inférieures (1-2)',
          };
        }
        if (['E', 'D'].includes(zone)) {
          return {
            isValid: false,
            message: 'Les produits fragiles ne doivent pas être placés dans les zones E (Électronique) ou D (Droguerie)',
          };
        }
        break;

      case ProductType.Liquid:
        if (gondole > 3) {
          return {
            isValid: false,
            message: 'Les produits liquides doivent être placés sur les gondoles 1-3',
          };
        }
        if (!['B', 'F'].includes(zone)) {
          return {
            isValid: false,
            message: 'Les produits liquides sont préférentiellement placés dans les zones B (Boissons) ou F (Frais)',
          };
        }
        break;

      case ProductType.Solid:
        // Solid products can be placed anywhere
        break;
    }

    return {isValid: true};
  }

  /**
   * Converts a legacy location code to the new format.
   * @param legacyCode - Legacy code (e.g., F1-R02-E3)
   * @returns New code (e.g., F-02-G3) or empty string if invalid
   */
  convertLegacyLocationCode(legacyCode: string): string {
    try {
      const [cleanCode] = legacyCode.split(' ');
      const parts = cleanCode.split('-');
      if (parts.length !== 3) return '';

      const zone = parts[0][0].toUpperCase();
      const rayon = parts[1].match(/R(\d+)/)?.[1].padStart(2, '0') ?? '01';
      const etagere = parts[2].match(/E(\d+)/)?.[1] ?? '1';
      return `${zone}-${rayon}-G${etagere}`;
    } catch (error) {
      console.error('Erreur lors de la conversion du code:', error);
      return '';
    }
  }
}
