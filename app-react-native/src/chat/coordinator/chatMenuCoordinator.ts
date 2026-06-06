import { MESSAGE_TYPE } from '../../constants/enums';
import type { Message } from '../../types';

export interface ChatMenuPermission {
  type: 'PRIVATE' | 'GROUP' | 'SYSTEM';
  isOwner: boolean;
  isManager: boolean;
  groupTopMessageId: number | null;
}

export interface ChatMenuMatrix {
  canCopy: boolean;
  canRecall: boolean;
  canQuote: boolean;
  canForward: boolean;
  canPin: boolean;
  canUnpin: boolean;
  canHidePin: boolean;
  canDelete: boolean;
  canDownloadFile: boolean;
}

function isTipMessage(message: Message): boolean {
  return (
    message.type === MESSAGE_TYPE.TIP_TIME ||
    message.type === MESSAGE_TYPE.TIP_TEXT
  );
}

function isNormalType(type: number): boolean {
  return type >= 0 && type < 10;
}

export function getChatMenuMatrix(
  message: Message,
  permission: ChatMenuPermission,
): ChatMenuMatrix {
  const isTip = isTipMessage(message);
  const canRecall =
    !!message.id &&
    (message.selfSend ||
      (permission.type === 'GROUP' && (permission.isOwner || permission.isManager)));
  const isPinnedMessage =
    permission.type === 'GROUP' &&
    message.id != null &&
    message.id === permission.groupTopMessageId;

  return {
    canCopy:
      !isTip &&
      (message.type === MESSAGE_TYPE.TEXT ||
        message.type === MESSAGE_TYPE.LOCATION),
    canRecall: !isTip && canRecall,
    canQuote: !isTip && !!message.id && isNormalType(message.type),
    canForward: !isTip && !!message.id && isNormalType(message.type),
    canPin:
      !isTip &&
      !isPinnedMessage &&
      !!message.id &&
      isNormalType(message.type) &&
      permission.type === 'GROUP' &&
      (permission.isOwner || permission.isManager),
    canUnpin: !isTip && isPinnedMessage && (permission.isOwner || permission.isManager),
    canHidePin: !isTip && isPinnedMessage && !(permission.isOwner || permission.isManager),
    canDelete: !isTip,
    canDownloadFile: !isTip && message.type === MESSAGE_TYPE.FILE,
  };
}
