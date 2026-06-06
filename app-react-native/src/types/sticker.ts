export interface StickerAlbum {
  id: number;
  name?: string | null;
  cover?: string | null;
  logoUrl?: string | null;
  count?: number;
}

export interface Sticker {
  id: number;
  albumId?: number | null;
  name?: string | null;
  url?: string | null;
  imageUrl?: string | null;
  thumbUrl?: string | null;
  width?: number;
  height?: number;
}

export interface CustomSticker {
  id: number;
  stickerId?: number | null;
  albumId?: number | null;
  name?: string | null;
  imageUrl?: string | null;
  thumbUrl?: string | null;
  width?: number;
  height?: number;
  orderNo?: number;
}

export interface CustomStickerAddRequest {
  name?: string;
  imageUrl: string;
  thumbUrl?: string | null;
  width?: number;
  height?: number;
}

