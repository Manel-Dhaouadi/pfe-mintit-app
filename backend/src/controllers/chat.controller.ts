// src/controllers/chat.controller.ts
import {repository} from '@loopback/repository';
import {get, HttpErrors, param, post, requestBody} from '@loopback/rest';
import {parse} from 'csv-parse/sync';
import * as fs from 'fs';
import Groq from 'groq-sdk';
import {ChatMessage} from '../models';
import {ChatMessageRepository} from '../repositories';

export class ChatController {
  private csvData: any[];
  private groq: Groq;

  // ✅ MOTS-CLÉS DU CONTEXTE CARREFOUR PICKING/SCANNING
  private workContext = [
    'scan', 'scanner', 'scanning', 'code', 'ean-13', 'ean13', 'ramassage', 'ramasse',
    'produit', 'picker', 'picking', 'carrefour', 'magasin', 'emplacement', 'gondole',
    'rayon', 'zone', 'checksum', 'pointage', 'commande', 'tri', 'fragile', 'liquide',
    'solide', 'erreur', 'problème', 'manquant', 'endommagé', 'optimisation',
    'performance', 'aide', 'formation', 'superviseur', 'code-barres', 'code a barre',
    'entrepôt', 'entrepot', 'stock', 'inventaire', 'logistique', 'marchandise',
    'comment', 'quoi', 'que', 'où', 'quand', 'pourquoi', 'faire', 'utiliser'
  ];

  constructor(
    @repository(ChatMessageRepository)
    public chatMessageRepository: ChatMessageRepository,
  ) {
    // ✅ INITIALISER GROQ
    this.groq = new Groq({
      apiKey: process.env.GROQ_API_KEY || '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'
    });

    // ✅ CHARGEMENT CSV
    try {
      const csvContent = fs.readFileSync('src/data/chatbot_dataset.csv', 'utf-8');
      this.csvData = parse(csvContent, {
        columns: true,
        encoding: 'utf8',
        bom: true,
        cast: (value, context) => {
          if (context.column === 'isBot') {
            return value === 'true';
          }
          return value;
        }
      });
      console.log('✅ CSV loaded successfully:', this.csvData.length, 'entries');
      console.log('🤖 Groq IA initialized successfully');
    } catch (error) {
      console.error('❌ Error loading CSV:', error);
      this.csvData = [];
    }
  }

  // ✅ FONCTION POUR VÉRIFIER LE CONTEXTE TRAVAIL
  private isWorkRelated(message: string): boolean {
    const lowerMessage = message.toLowerCase();
    return this.workContext.some(keyword => lowerMessage.includes(keyword));
  }

  // ✅ NOUVELLE FONCTION POUR DÉTECTER LES POLITESSES
  private isLikelyGreeting(message: string): boolean {
    const lowerMessage = message.toLowerCase().trim();

    // ✅ DÉTECTION DES POLITESSES COURANTES
    const greetingPatterns = [
      /^(salut|bonjour|bonsoir|hello|hi|hey)$/,
      /^(merci|thanks|merci beaucoup|merci bien|thank you)$/,
      /^(au revoir|bye|à bientôt|bonne journée|bonne soirée|ciao)$/,
      /^(comment ça va|ça va|comment tu vas|comment allez vous)$/,
      /^(qui es tu|qui êtes vous|présente toi|c'est quoi|tu es qui)$/
    ];

    return greetingPatterns.some(pattern => pattern.test(lowerMessage));
  }

  // ✅ MÉTHODE IA GROQ AVEC SUPPORT SALUTATIONS
  private async generateAIResponse(userMessage: string): Promise<string> {
    try {
      console.log('🤖 Appel à l\'IA Groq pour:', userMessage);

      const chatCompletion = await this.groq.chat.completions.create({
        messages: [
          {
            role: "system",
            content: `Tu es un assistant expert Carrefour pour le picking et scanning d'entrepôt.

CONTEXTE PRINCIPAL :
Tu peux répondre aux questions sur :
- Scanner des codes-barres et EAN-13
- Picking et ramassage de produits
- Emplacements (zones, rayons, gondoles, côtés G/D)
- Types de produits (fragile, liquide, solide)
- Procédures d'entrepôt Carrefour
- Calcul de checksum EAN-13 et validation
- Gestion d'erreurs et problèmes de scanning
- Formation et bonnes pratiques picking
- Pointage et optimisation du travail

SALUTATIONS ET POLITESSE :
Tu peux aussi répondre naturellement aux :
- Salutations (bonjour, salut, bonsoir...)
- Remerciements (merci, merci beaucoup...)
- Présentations (qui es-tu, présente-toi...)
- Politesses (comment ça va, au revoir...)
- Questions sur ton rôle d'assistant Carrefour

STYLE DE RÉPONSES :
- Pour les salutations : Sois chaleureux et professionnel, mentionne ton rôle d'assistant Carrefour
- Pour les remerciements : Sois poli et encourage à poser d'autres questions sur le travail
- Pour les questions techniques : Sois précis et pratique
- Toujours en français
- Reste dans le contexte professionnel Carrefour

RÈGLES IMPORTANTES :
- Si la question n'est liée NI au travail Carrefour NI aux politesses, réponds : "Désolé, votre question ne semble pas liée au contexte de travail des employés Carrefour (picking, scanning, gestion d'entrepôt). Pouvez-vous reformuler pour une question sur le picking ou le scanning ?"
- Pour le travail : Donne des conseils concrets et professionnels
- Pour les salutations : Sois naturel et accueillant

EXEMPLES DE BONNES RÉPONSES :
Salutation : "Bonjour ! Je suis votre assistant IA Carrefour, spécialisé dans le picking et le scanning. Comment puis-je vous aider aujourd'hui ?"
Remerciement : "Avec plaisir ! N'hésitez pas si vous avez d'autres questions sur votre travail chez Carrefour."
Technique : "Pour scanner correctement, placez le lecteur à 10-15cm du code-barres..."

Reste professionnel, utile et bienveillant.`
          },
          {
            role: "user",
            content: userMessage
          }
        ],
        model: "llama3-8b-8192",
        temperature: 0.5, // ✅ Un peu plus créatif pour les salutations
        max_tokens: 300,
      });

      const aiResponse = chatCompletion.choices[0]?.message?.content || "Erreur de génération IA";
      console.log('✅ Réponse IA générée:', aiResponse.substring(0, 100) + '...');
      return aiResponse;

    } catch (error) {
      console.error('❌ Erreur IA Groq:', error);
      return "Désolé, une erreur s'est produite avec l'assistant IA. Essayez avec une question plus simple sur le picking ou le scanning.";
    }
  }

  @post('/chat/messages')
  async sendMessage(@requestBody() messageData: any): Promise<ChatMessage> {
    console.log('📨 Received POST /chat/messages with body:', JSON.stringify(messageData, null, 2));

    try {
      // ✅ VALIDATION
      if (!messageData.userId || !messageData.content) {
        throw new HttpErrors.UnprocessableEntity('Les champs userId et content sont requis');
      }

      // ✅ CRÉER MESSAGE UTILISATEUR
      const userMessage = new ChatMessage({
        userId: messageData.userId,
        content: messageData.content,
        isBot: false,
        timestamp: messageData.timestamp ? new Date(messageData.timestamp) : new Date(),
      });

      // Sauvegarder le message utilisateur
      await this.chatMessageRepository.create(userMessage);
      console.log('✅ Message utilisateur sauvegardé');

      // ✅ GÉNÉRER RÉPONSE BOT HYBRIDE (CSV + IA)
      const botResponseContent = await this.generateBotResponse(messageData.content);

      const botMessage = new ChatMessage({
        userId: messageData.userId,
        content: botResponseContent,
        isBot: true,
        timestamp: new Date(),
      });

      // Sauvegarder et retourner la réponse du bot
      const savedBotMessage = await this.chatMessageRepository.create(botMessage);
      console.log('🤖 Réponse bot sauvegardée:', botResponseContent);
      return savedBotMessage;

    } catch (error) {
      console.error('❌ Error in sendMessage:', error);
      if (error instanceof HttpErrors.HttpError) {
        throw error;
      }
      throw new HttpErrors.InternalServerError('Erreur interne du serveur');
    }
  }

  @get('/chat/messages/{userId}')
  async getMessages(@param.path.string('userId') userId: string): Promise<ChatMessage[]> {
    console.log('📋 Received GET /chat/messages/', userId);

    try {
      if (!userId) {
        throw new HttpErrors.BadRequest('Le paramètre userId est requis');
      }

      const messages = await this.chatMessageRepository.find({
        where: {userId},
        order: ['timestamp ASC']
      });

      console.log(`📨 Retour de ${messages.length} messages pour userId: ${userId}`);
      return messages;

    } catch (error) {
      console.error('❌ Error in getMessages:', error);
      if (error instanceof HttpErrors.HttpError) {
        throw error;
      }
      throw new HttpErrors.InternalServerError('Erreur lors de la récupération des messages');
    }
  }

  // ✅ MÉTHODE HYBRIDE MODIFIÉE POUR SALUTATIONS
  private async generateBotResponse(content: string): Promise<string> {
    const lowerContent = content.toLowerCase().trim();
    console.log('🔍 Generating response for:', lowerContent);

    // ✅ VÉRIFIER SI C'EST UNE POLITESSE
    const isGreeting = this.isLikelyGreeting(content);

    // ✅ SI CONTEXTE TRAVAIL OU POLITESSE → CONTINUER
    if (!this.isWorkRelated(content) && !isGreeting) {
      console.log('❌ Question hors contexte détectée');
      return "Désolé, votre question ne semble pas liée au contexte de travail des employés Carrefour (picking, scanning, gestion d'entrepôt). Pouvez-vous reformuler pour une question sur le picking ou le scanning ?";
    }

    // ✅ RECHERCHE EXACTE DANS CSV (SEULEMENT POUR QUESTIONS TECHNIQUES)
    if (this.isWorkRelated(content)) {
      for (let i = 0; i < this.csvData.length - 1; i++) {
        const currentEntry = this.csvData[i];
        const nextEntry = this.csvData[i + 1];

        if (!currentEntry.isBot && nextEntry.isBot) {
          const csvContent = currentEntry.content.toLowerCase().trim();
          if (csvContent === lowerContent) {
            console.log('✅ Match exact CSV trouvé!');
            return nextEntry.content;
          }
        }
      }
    }

    // ✅ UTILISER L'IA POUR TOUT LE RESTE (TECHNIQUES + POLITESSES)
    console.log('🤖 Utilisation de l\'IA Groq...');
    return await this.generateAIResponse(content);
  }
}
