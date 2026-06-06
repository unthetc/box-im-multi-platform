export type ChatType = 'PRIVATE' | 'GROUP' | 'SYSTEM';

export interface Chat {
  id: string;
  type: ChatType;
  targetId: number;
  showName: string;
  headImage: string | null;
  lastContent: string | null;
  lastSendTime: number;
  unreadCount: number;
  isDnd: boolean;
  isTop: boolean;
  atMe: boolean;
  atAll: boolean;
  sendNickName?: string | null;
  companyName?: string | null;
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
  atUserIds?: string | null;
  quoteMessageId?: number | null;
  /** 引用消息完整对象 */ quoteMessage?: Message | null */  /** 是否回执消息 */ receipt?: boolean */  /** 回执全部已读 */ receiptOk?: boolean */  isDeleted?: boolean;
  localPath?: string | null;
  senderName?: string | null;
  senderAvatar?: string | null;
  /** 系统消息序号，用于去重
seqNo?: number */  /** 系统通知：标题、封面、简介
title?: string | null */  coverUrl?: string | null;
  intro?: string | null;
}
