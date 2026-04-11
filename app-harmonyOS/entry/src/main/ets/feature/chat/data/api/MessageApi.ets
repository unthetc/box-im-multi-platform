
import { httpPost, httpPut, httpGet, httpDelete } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';

export interface MessageRequest {
  recvId?: number | null;
  groupId?: number | null;
  content: string;
  type: number;
  atUserIds?: number[] | null;
  quoteMessageId?: number | null;
  receipt?: boolean;
}

export interface QuoteMessageInfo {
  id: number;
  sendId: number;
  sendNickName: string | null;
  content: string;
  type: number;
}

export interface SendMessageResponse {
  id: number;
  sendTime: number;
  status: number;
  content?: string | null;
  quoteMessage?: QuoteMessageInfo | null;
}

export function sendPrivateMessageApi(req: MessageRequest): Promise<ApiResponse<SendMessageResponse>> {
  return httpPost<SendMessageResponse>('message/private/send', req as object);
}

export function sendGroupMessageApi(req: MessageRequest): Promise<ApiResponse<SendMessageResponse>> {
  return httpPost<SendMessageResponse>('message/group/send', req as object);
}


export function recallPrivateMessageApi(messageId: number): Promise<ApiResponse<object>> {
  return httpDelete<object>(`message/private/recall/${messageId}`);
}


export function recallGroupMessageApi(messageId: number): Promise<ApiResponse<object>> {
  return httpDelete<object>(`message/group/recall/${messageId}`);
}


export function markPrivateAsReadApi(friendId: number): Promise<ApiResponse<object>> {
  return httpPut<object>(`message/private/readed?friendId=${friendId}`);
}


export function markGroupAsReadApi(groupId: number): Promise<ApiResponse<object>> {
  return httpPut<object>(`message/group/readed?groupId=${groupId}`);
}


export interface OfflineMessageItem {
  id: number;
  sendId: number;
  recvId?: number | null;
  groupId?: number | null;
  type: number;
  content: string | null;
  sendTime: number;
  status: number;
  sendNickName?: string | null;
  sendHeadImage?: string | null;
  atUserIds?: number[] | null;
  readedCount?: number;
  
  receiptOk?: boolean;
  quoteMessageId?: number | null;
}


export function loadPrivateOfflineMessagesApi(minId: number = 0): Promise<ApiResponse<OfflineMessageItem[]>> {
  return httpGet<OfflineMessageItem[]>(`message/private/loadOfflineMessage?minId=${minId}`);
}


export function loadGroupOfflineMessagesApi(minId: number = 0): Promise<ApiResponse<OfflineMessageItem[]>> {
  return httpGet<OfflineMessageItem[]>(`message/group/loadOfflineMessage?minId=${minId}`);
}
