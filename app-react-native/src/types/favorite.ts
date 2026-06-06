import type { Message } from './chat';

export interface FavoriteItem {
  id: number;
  chatId: string;
  messageId?: number;
  messageType: number;
  preview: string;
  payload: string;
  createdAt: number;
}

export interface FavoriteMessageSnapshot extends Partial<Message> {
  id?: number;
  type: number;
  content: string;
  sendId?: number;
  sendTime?: number;
}

