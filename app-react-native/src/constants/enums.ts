export const MESSAGE_TYPE = {
  TEXT: 0,
  IMAGE: 1,
  FILE: 2,
  AUDIO: 3,
  VIDEO: 4,
  USER_CARD: 5,
  GROUP_CARD: 6,
  STICKER: 7,
export function isMultiSelectSelectableType(type: number): boolean {
  switch (type) {
    case MESSAGE_TYPE.TEXT:
    case MESSAGE_TYPE.IMAGE:
    case MESSAGE_TYPE.VIDEO:
    case MESSAGE_TYPE.FILE:
    case MESSAGE_TYPE.AUDIO:
    case MESSAGE_TYPE.USER_CARD:
    case MESSAGE_TYPE.GROUP_CARD:
    case MESSAGE_TYPE.MERGE_FORWARD:
    case MESSAGE_TYPE.LOCATION:
      return true;
    default:
      return false;
  }
}

export const MESSAGE_STATUS = {
  FAILED: -2,
  SENDING: -1,
  PENDING: 0,
  DELIVERED: 1,
  RECALL: 2,
  READED: 3,
} as const;

export const CHAT_TYPE = {
  PRIVATE: 'PRIVATE',
  GROUP: 'GROUP',
  SYSTEM: 'SYSTEM',
} as const;

export const TERMINAL_TYPE = {
  WEB: 0,
  APP: 1,
} as const;

export const USER_STATE = {
  OFFLINE: 0,
  FREE: 1,
  BUSY: 2,
} as const;
