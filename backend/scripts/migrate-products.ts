// backend/src/scripts/migrate-products.ts

/**
 * Script de migration pour ajouter les nouveaux champs aux produits
 * et convertir les codes d'emplacement legacy.
 */

import {MongoClient} from 'mongodb';

// Configurer les paramètres de connexion à MongoDB
const DB_URL = 'mongodb://localhost:27017'; // Modifiez selon votre configuration
const DB_NAME = 'carrefourdb'; // Modifiez selon votre configuration

/**
 * Convertit un code d'emplacement legacy au nouveau format
 */
function convertLegacyLocationCode(legacyCode: string): string | null {
  try {
    // Format attendu: "F1-R02-E3 (Frais-Rayon2-Étagère3)"
    const codeParts = legacyCode.split(' ');
    const cleanCode = codeParts[0];
    const parts = cleanCode.split('-');

    if (parts.length !== 3) {
      return null;
    }

    // Extraire la zone (première lettre seulement)
    const zone = parts[0].substring(0, 1).toUpperCase();

    // Extraire le rayon (numéros après R)
    const rayonMatch = parts[1].match(/R(\d+)/);
    const rayon = rayonMatch ? rayonMatch[1].padStart(2, '0') : '01';

    // Extraire l'étagère
    const etagereMatch = parts[2].match(/E(\d+)/);
    const etagere = etagereMatch ? etagereMatch[1] : '1';

    // Par défaut, on considère que les étagères sont à gauche
    const cote = 'G';

    return `${zone}-${rayon}-${cote}${etagere}`;
  } catch (error) {
    console.error('Erreur lors de la conversion du code:', error);
    return null;
  }
}

/**
 * Fonction principale de migration
 */
async function main() {
  console.log('Démarrage de la migration des produits...');

  let client: MongoClient | null = null;

  try {
    // Connexion à MongoDB
    console.log(`Connexion à MongoDB: ${DB_URL}/${DB_NAME}`);
    client = await MongoClient.connect(DB_URL);
    const db = client.db(DB_NAME);

    // Accéder à la collection Product
    const collection = db.collection('Product');
    console.log('Connexion à la collection Product réussie');

    console.log('Étape 1: Ajout des nouveaux champs à tous les produits...');
    // Ajouter les nouveaux champs à tous les produits
    const result = await collection.updateMany(
      {},
      {
        $set: {
          isLiquid: false,
          isHeavy: false,
          isPerishable: false,
          isPrecious: false,
          isPopular: false,
          lastLocationUpdate: new Date(),
        },
        $setOnInsert: {
          coordinates: {x: 0, y: 0},
        }
      },
      {upsert: false}
    );

    console.log(`${result.modifiedCount} produits modifiés avec les nouveaux attributs de base`);

    console.log('Étape 2: Définition des produits liquides...');
    // Définir certains produits comme liquides en se basant sur leurs noms
    const liquidResult = await collection.updateMany(
      {
        $or: [
          {name: {$regex: /jus|lait|eau|liquide|huile|sauce|sirop/i}},
          {category: {$regex: /boisson|liquide/i}}
        ]
      },
      {$set: {isLiquid: true}}
    );

    console.log(`${liquidResult.modifiedCount} produits définis comme liquides`);

    console.log('Étape 3: Définition des produits lourds...');
    // Définir certains produits comme lourds en se basant sur leurs noms
    const heavyResult = await collection.updateMany(
      {
        $or: [
          {name: {$regex: /pack|bouteille|kg|litre|sac/i}}
        ]
      },
      {$set: {isHeavy: true}}
    );

    console.log(`${heavyResult.modifiedCount} produits définis comme lourds`);

    console.log('Étape 4: Définition des produits périssables...');
    // Définir certains produits comme périssables en se basant sur leurs noms et catégories
    const perishableResult = await collection.updateMany(
      {
        $or: [
          {name: {$regex: /frais|viande|poisson|fruit|légume|yaourt/i}},
          {category: {$regex: /frais|viande|poisson|fruit|légume|yaourt/i}}
        ]
      },
      {$set: {isPerishable: true}}
    );

    console.log(`${perishableResult.modifiedCount} produits définis comme périssables`);

    console.log('Étape 5: Définition des produits précieux...');
    // Définir certains produits comme précieux
    const preciousResult = await collection.updateMany(
      {
        $or: [
          {name: {$regex: /électronique|luxe|précieux|cher|bijou/i}},
          {price: {$gt: 100}}
        ]
      },
      {$set: {isPrecious: true}}
    );

    console.log(`${preciousResult.modifiedCount} produits définis comme précieux`);

    console.log('Étape 6: Définition des produits populaires...');
    // Définir certains produits comme populaires
    const popularResult = await collection.updateMany(
      {
        $or: [
          {onPromotion: true},
          {isFeatured: true},
          {stock: {$lt: 50}} // Produits à faible stock (forte demande)
        ]
      },
      {$set: {isPopular: true}}
    );

    console.log(`${popularResult.modifiedCount} produits définis comme populaires`);

    console.log('Étape 7: Conversion des codes d\'emplacement legacy...');
    // Convertir les codes d'emplacement legacy pour les produits qui en ont
    const cursor = collection.find({locationCode: {$regex: /^[A-Z][0-9]-R[0-9]{2}-E[0-9]/}});

    let updatedCount = 0;
    for await (const product of cursor) {
      const legacyCode = product.locationCode;
      const newCode = convertLegacyLocationCode(legacyCode);

      if (newCode) {
        await collection.updateOne(
          {_id: product._id},
          {$set: {locationCode: newCode}}
        );
        updatedCount++;
      }
    }

    console.log(`${updatedCount} codes d'emplacement convertis du format legacy au nouveau format`);

    console.log('Migration des produits terminée avec succès');
  } catch (error) {
    console.error('Erreur lors de la migration:', error);
    process.exit(1);
  } finally {
    // Fermer la connexion MongoDB
    if (client) {
      await client.close();
      console.log('Connexion MongoDB fermée');
    }
  }

  // Sortir proprement
  process.exit(0);
}

// Exécuter le script si lancé directement
if (require.main === module) {
  main().catch(err => {
    console.error('Erreur non gérée:', err);
    process.exit(1);
  });
}
