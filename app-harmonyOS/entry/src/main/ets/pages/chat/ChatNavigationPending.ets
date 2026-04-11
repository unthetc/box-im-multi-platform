
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';

let pendingScrollToMessageId: number = 0;


export function parseBackStepsToMainParam(raw: string | number | Object | undefined): number {
  if (typeof raw !== 'string' && typeof raw !== 'number') {
    return 1;
  }
  if (raw === '2' || raw === 2) {
    return 2;
  }
  if (raw === '3' || raw === 3) {
    return 3;
  }
  if (raw === '4' || raw === 4) {
    return 4;
  }
  if (raw === '5' || raw === 5) {
    return 5;
  }
  return 1;
}


export function exitHistoryStackOpenChatAtMessage(
  navigateBack: () => void,
  chatId: string,
  messageId: number,
  backCount: number
): void {
  if (chatId.length === 0 || backCount <= 0) {
    return;
  }
  GlobalStateManager.emitOpenChatRequest({ chatId: chatId, messageId: messageId });
  const popOnce = (left: number): void => {
    if (left <= 0) {
      return;
    }
    try {
      navigateBack();
    } catch (_e) {
      return;
    }
    if (left > 1) {
      setTimeout((): void => {
        popOnce(left - 1);
      }, 50);
    }
  };
  popOnce(backCount);
}

export function setPendingScrollToMessageId(id: number): void {
  pendingScrollToMessageId = id;
}


export function getPendingScrollToMessageId(): number {
  return pendingScrollToMessageId;
}

export function clearPendingScrollToMessageId(): void {
  pendingScrollToMessageId = 0;
}

export function takePendingScrollToMessageId(): number {
  const t = pendingScrollToMessageId;
  pendingScrollToMessageId = 0;
  return t;
}
