const { MongoClient } = require('mongodb');

async function main() {
  const url = 'mongodb://localhost:27017'; // Changez si nécessaire
  const dbName = 'carrefour';

  console.log(`Tentative de connexion à MongoDB: ${url}`);

  try {
    const client = new MongoClient(url, { useNewUrlParser: true, useUnifiedTopology: true });
    await client.connect();
    console.log('Connexion à MongoDB établie avec succès');

    const db = client.db(dbName);
    console.log(`Base de données sélectionnée: ${dbName}`);

    // Lister toutes les collections
    const collections = await db.listCollections().toArray();
    console.log('Collections disponibles:', collections.map(c => c.name));

    // Vérifier la collection "orders"
    const ordersCollection = collections.find(c => c.name === 'orders');
    if (ordersCollection) {
      console.log('Collection "orders" trouvée');

      // Compter les documents
      const count = await db.collection('orders').countDocuments();
      console.log(`Nombre de documents dans la collection "orders": ${count}`);

      // Récupérer les documents
      const orders = await db.collection('orders').find({}).toArray();
      console.log('Documents trouvés:', JSON.stringify(orders, null, 2));
    } else {
      console.log('Collection "orders" introuvable');
    }

    await client.close();
  } catch (error) {
    console.error('Erreur lors de la connexion à MongoDB:', error);
  }
}

main().catch(console.error);
