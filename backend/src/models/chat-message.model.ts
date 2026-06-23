import {Entity, model, property} from '@loopback/repository';

@model()
export class ChatMessage extends Entity {
  @property({type: 'string', id: true, generated: true})
  id?: string;

  @property({type: 'string', required: true})
  userId: string;

  @property({type: 'string', required: true})
  content: string;

  @property({type: 'boolean', default: false})
  isBot: boolean;

  @property({type: 'date', default: () => new Date()})
  timestamp: Date;

  constructor(data?: Partial<ChatMessage>) {
    super(data);
  }
}

// Define ChatMessageRelations as an empty interface (or add relations if needed)
export interface ChatMessageRelations {
  // describe navigational properties here
  // Example if you had relations:
  // user?: UserWithRelations;
}

// Export the type that combines the model and its relations
export type ChatMessageWithRelations = ChatMessage & ChatMessageRelations;
