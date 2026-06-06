export interface SendMessageResult {
  id: number;
  sendTime: number;
  status: number;
export function loadPrivateOfflineMessage(minId: number) {
  return api.get<Array<Record<string, unknown>>>(`message/private/loadOfflineMessage?minId=${minId}`);
}

export function loadGroupOfflineMessage(minId: number) {
  return api.get<Array<Record<string, unknown>>>(`message/group/loadOfflineMessage?minId=${minId}`);
}

export function loadSystemOfflineMessage(minSeqNo: number) {
  return api.get<Array<Record<string, unknown>>>(`message/system/loadOfflineMessage?minSeqNo=${minSeqNo}`);
}

export function sendPrivateMessage(body: SendPrivateMessageBody) {
  return api.post<SendMessageResult>('message/private/send', body);
}

export function sendGroupMessage(body: SendGroupMessageBody) {
  return api.post<SendMessageResult>('message/group/send', body);
}

export function recallPrivateMessage(messageId: number) {
  return api.delete<unknown>(`message/private/recall/${messageId}`);
}

export function recallGroupMessage(messageId: number) {
  return api.delete<unknown>(`message/group/recall/${messageId}`);
}

export function readedPrivateMessage(friendId: number) {
  return api.put<unknown>(`message/private/readed?friendId=${friendId}`);
}

export function readedGroupMessage(groupId: number) {
  return api.put<unknown>(`message/group/readed?groupId=${groupId}`);
}

export function getSystemContent(id: number) {
  return api.get<SystemContentResponse>(`message/system/content?id=${id}`);
}

export function readedSystemMessage(maxSeqNo: number) {
  return api.put<unknown>(`message/system/readed?maxSeqNo=${maxSeqNo}`);
}
