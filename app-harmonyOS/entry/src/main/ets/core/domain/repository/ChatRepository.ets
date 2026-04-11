import type { Chat } from '../model/Chat';
import type { Message, QuoteMessageRef } from '../model/Message';


export interface ChatMessageSearchResult {
  chatId: string;
  showName: string;
  headImage: string | null;
  matchCount: number;
  messageId: number;
  sendTime: number;
  
  previewText: string;
}


export interface SendMessageOptions {
  quoteMessageId?: number;
  
  quoteSnapshot?: QuoteMessageRef | null;
  atUserIds?: number[] | null;
  receipt?: boolean;
}

export interface ChatRepository {
  getChats(): Promise<Chat[]>;
  
  getChat(chatId: string): Promise<Chat | null>;
  refreshChats(): Promise<void>;
  getMessages(chatId: string): Promise<Message[]>;
  
  getMessagesWithTimeTips(chatId: string): Promise<Message[]>;
  
  updateChatFromFriend(chatId: string, showName?: string, headImage?: string | null): Promise<void>;
  
  updateChatFromUser(chatId: string, showName?: string, headImage?: string | null): Promise<void>;
  
  openChat(chat: Chat): void;
  
  deleteChat(chatId: string): Promise<void>;
  
  deleteLocalMessage(chatId: string, messageId: number): Promise<void>;
  
  deleteAllMessages(chatId: string): Promise<void>;
  
  setChatTop(chatId: string, isTop: boolean): Promise<void>;
  
  setChatDnd(chatId: string, isDnd: boolean): Promise<void>;
  
  sendMessage(chat: Chat, content: string, opts?: SendMessageOptions): Promise<Message>;
  
  forwardMessage(chat: Chat, source: Message): Promise<Message>;
  
  sendImageMessage(chat: Chat, fileUri: string): Promise<Message>;
  
  sendVideoMessage(chat: Chat, fileUri: string): Promise<Message>;
  
  sendFileMessage(chat: Chat, fileUri: string, displayName: string, fileSizeBytes: number): Promise<Message>;
  
  sendAudioMessage(chat: Chat, fileUri: string, durationSec: number): Promise<Message>;
  
  sendLocationMessage(chat: Chat, contentJson: string, opts?: SendMessageOptions): Promise<Message>;
  
  sendStickerMessage(chat: Chat, stickerContentJson: string, opts?: SendMessageOptions): Promise<Message>;
  
  registerChatMessageListener(chatId: string, onUpdate: () => void): void;
  unregisterChatMessageListener(chatId: string, onUpdate: () => void): void;
  
  addMessageToChat(chatId: string, message: Message, chat?: Chat): Promise<void>;
  
  applyRecallFromWs?(chatId: string, recalledMessageId: number, recallSenderId: number, recallSenderNickName?: string | null, eventSendTime?: number): Promise<void>;
  
  applyReceiptFromWs?(chatId: string, messageId: number, readedCount: number, receiptOk: boolean): Promise<void>;
  
  applyReadedFromWs?(chatId: string, resetAt: boolean): Promise<void>;
  
  applyPrivateReceiptFromWs?(chatId: string, maxIdInclusive?: number): Promise<void>;
  
  setActiveChatId?(chatId: string | null): void;
  getActiveChatId?(): string;
  
  markAsRead(chat: Chat): Promise<void>;
  
  recallMessage(chat: Chat, messageId: number): Promise<boolean>;
  
  loadOfflineMessages(): Promise<void>;
  
  loadOlderMessagesBefore(chatId: string, oldestSendTimeExclusive: number): Promise<number>;
  
  loadEntireChatHistoryForSearch(chatId: string): Promise<Message[]>;
  
  clearAllLocalMessagesAndChats(): Promise<void>;
  
  searchMessagesLocal(keyword: string, maxChats?: number): Promise<ChatMessageSearchResult[]>;
  
  ensureMessageInList(chatId: string, messageId: number): Promise<void>;
  
  searchMessagesInChat(chatId: string, keyword: string, limit?: number): Promise<Message[]>;
}
