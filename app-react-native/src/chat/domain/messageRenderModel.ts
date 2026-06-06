import type { Message } from '../../types';
import type { DecodedMessageJsonContent } from './content';

export type MessageRenderKind =
  | 'text'
  | 'image'
  | 'video'
  | 'file'
  | 'audio'
  | 'userCard'
  | 'groupCard'
  | 'sticker'
  | 'location'
  | 'mergeForward'
  | 'tip'
  | 'rtc'
  | 'fallback';

export interface MessageRenderModel {
  message: Message;
  kind: MessageRenderKind;
  decodedContent: DecodedMessageJsonContent;
}
