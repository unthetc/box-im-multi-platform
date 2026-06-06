import { MESSAGE_TYPE } from '../../constants/enums';
import type { Message } from '../../types';
import type {
  AudioJsonContent,
  DecodedMessageJsonContent,
  FileJsonContent,
  GroupCardJsonContent,
  ImageJsonContent,
  StickerJsonContent,
  UserCardJsonContent,
  VideoJsonContent,
} from './content';
import type { MessageRenderKind, MessageRenderModel } from './messageRenderModel';

function parseJsonObject(value: string | null | undefined): Record<string, unknown> {
  if (!value) {
    return {};
  }

  try {
    const parsed: unknown = JSON.parse(value);
    return typeof parsed === 'object' && parsed !== null
      ? (parsed as Record<string, unknown>)
      : {};
  } catch {
    return {};
  }
}

function decodeByType(type: number, content: string): DecodedMessageJsonContent {
  const parsed = parseJsonObject(content);

  if (type === MESSAGE_TYPE.IMAGE) {
    return { image: parsed as ImageJsonContent };
  }
  if (type === MESSAGE_TYPE.FILE) {
    return { file: parsed as FileJsonContent };
  }
  if (type === MESSAGE_TYPE.VIDEO) {
    return { video: parsed as VideoJsonContent };
  }
  if (type === MESSAGE_TYPE.AUDIO) {
    return { audio: parsed as AudioJsonContent };
  }
  if (type === MESSAGE_TYPE.USER_CARD) {
    return { userCard: parsed as UserCardJsonContent };
  }
  if (type === MESSAGE_TYPE.GROUP_CARD) {
    return { groupCard: parsed as GroupCardJsonContent };
  }
  if (type === MESSAGE_TYPE.STICKER) {
    return { sticker: parsed as StickerJsonContent };
  }
  if (type === MESSAGE_TYPE.LOCATION) {
    return {
      location: {
        name: typeof parsed.name === 'string' ? parsed.name : undefined,
        address: typeof parsed.address === 'string' ? parsed.address : undefined,
        latitude:
          typeof parsed.latitude === 'number' ? parsed.latitude : undefined,
        longitude:
          typeof parsed.longitude === 'number' ? parsed.longitude : undefined,
        lat: typeof parsed.lat === 'number' ? parsed.lat : undefined,
        lng: typeof parsed.lng === 'number' ? parsed.lng : undefined,
      },
    };
  }
  if (type === MESSAGE_TYPE.MERGE_FORWARD) {
    return {
      mergeForward: {
        title: typeof parsed.title === 'string' ? parsed.title : undefined,
        messages: Array.isArray(parsed.messages) ? parsed.messages : undefined,
        chatType:
          typeof parsed.chatType === 'string' ? parsed.chatType : undefined,
      },
    };
  }

  return {};
}

function getRenderKind(type: number): MessageRenderKind {
  if (type === MESSAGE_TYPE.TEXT) return 'text';
  if (type === MESSAGE_TYPE.IMAGE) return 'image';
  if (type === MESSAGE_TYPE.VIDEO) return 'video';
  if (type === MESSAGE_TYPE.FILE) return 'file';
  if (type === MESSAGE_TYPE.AUDIO) return 'audio';
  if (type === MESSAGE_TYPE.USER_CARD) return 'userCard';
  if (type === MESSAGE_TYPE.GROUP_CARD) return 'groupCard';
  if (type === MESSAGE_TYPE.STICKER) return 'sticker';
  if (type === MESSAGE_TYPE.LOCATION) return 'location';
  if (type === MESSAGE_TYPE.MERGE_FORWARD) return 'mergeForward';
  if (type === MESSAGE_TYPE.TIP_TIME || type === MESSAGE_TYPE.TIP_TEXT) return 'tip';
  if (type === MESSAGE_TYPE.ACT_RT_VOICE || type === MESSAGE_TYPE.ACT_RT_VIDEO) return 'rtc';
  // RECALL / SYSTEM_MESSAGE 历史上走 fallback；keyed JSON 由 renderFallback 内的兜底解析负责
  return 'fallback';
}

export function decodeMessageContent(message: Message): MessageRenderModel {
  return {
    message,
    kind: getRenderKind(message.type),
    decodedContent: decodeByType(message.type, message.content),
  };
}

export function decodeMessageList(messages: Message[]): MessageRenderModel[] {
  return messages.map(decodeMessageContent);
}

  const parsed = parseJsonObject(content);
  const url = typeof parsed.url === 'string' ? parsed.url : '';
  if (!url) return null;
  const nameRaw =
    (typeof parsed.name === 'string' && parsed.name) ||
    (typeof parsed.fileName === 'string' && parsed.fileName) ||
    '';
  const name = (nameRaw || fallbackName).trim() || fallbackName;
  return {
    name,
    size: Number(parsed.size) || 0,
    url,
  };
}

  const parsed = parseJsonObject(content);
  const d = parsed.duration;
  if (typeof d === 'number' && Number.isFinite(d)) return d;
  const n = Number(d);
  return Number.isFinite(n) ? n : 0;
}
