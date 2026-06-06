import type { Message } from '../../types';

export interface ImageJsonContent {
  url?: string;
  thumbUrl?: string;
  originUrl?: string;
}

export interface FileJsonContent {
  name?: string;
  fileName?: string;
  size?: number;
  url?: string;
}

export interface VideoJsonContent {
  videoUrl?: string;
  url?: string;
  coverUrl?: string;
  duration?: number;
}

export interface AudioJsonContent {
  url?: string;
  duration?: number;
}

export interface UserCardJsonContent {
  nickName?: string;
  headImage?: string | null;
}

export interface GroupCardJsonContent {
  groupName?: string;
  headImage?: string | null;
}

export interface StickerJsonContent {
  id?: number;
  albumId?: number;
  name?: string;
  url?: string;
  imageUrl?: string;
  thumbUrl?: string;
  width?: number;
  height?: number;
}

export interface LocationJsonContent {
  name?: string;
  address?: string;
  latitude?: number;
  longitude?: number;
  lat?: number;
  lng?: number;
}

export interface DecodedMessageJsonContent {
  image?: ImageJsonContent;
  file?: FileJsonContent;
  video?: VideoJsonContent;
  audio?: AudioJsonContent;
  userCard?: UserCardJsonContent;
  groupCard?: GroupCardJsonContent;
  sticker?: StickerJsonContent;
  location?: LocationJsonContent;
  mergeForward?: MergeForwardPayload;
}

export interface MessageWithDecodedContent extends Message {
  decodedContent?: DecodedMessageJsonContent;
}
