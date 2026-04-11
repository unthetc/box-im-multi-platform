
let pendingChatIdFromPush: string = '';
let pendingMessageIdFromPush: number = 0;

export class PendingPushNavigation {
  chatId: string;
  messageId: number;
  constructor(chatId: string, messageId: number) {
    this.chatId = chatId;
    this.messageId = messageId;
  }
}

export function setPendingNavigationFromPush(chatId: string, messageId: number = 0): void {
  pendingChatIdFromPush = chatId != null ? chatId.trim() : '';
  pendingMessageIdFromPush = messageId > 0 ? messageId : 0;
}

export function takePendingNavigationFromPush(): PendingPushNavigation {
  const c = pendingChatIdFromPush;
  const m = pendingMessageIdFromPush;
  pendingChatIdFromPush = '';
  pendingMessageIdFromPush = 0;
  return new PendingPushNavigation(c, m);
}
