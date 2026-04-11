

export interface QuoteMessageRef {
  id: number;
  sendId: number;
  sendNickName?: string | null;
  content: string;
  type: number;
  status?: number;
}

export interface Message {
  id: number;
  chatId: string;
  tmpId?: string | null;
  sendId: number;
  recvId?: number | null;
  groupId?: number | null;
  type: number;
  content: string;
  sendTime: number;
  status: number;
  selfSend: boolean;
  readedCount?: number;
  atUserIds?: number[] | null;
  quoteMessageId?: number | null;
  
  quoteMessage?: QuoteMessageRef | null;
  isDeleted?: boolean;
  localPath?: string | null;
  receipt?: boolean;
  
  receiptOk?: boolean;
  senderName?: string | null;
  senderAvatar?: string | null;
}
