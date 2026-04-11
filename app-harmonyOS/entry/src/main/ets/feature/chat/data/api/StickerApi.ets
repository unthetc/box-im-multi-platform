
import { httpGet } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';


export interface StickerAlbumDto {
  id: number;
  name?: string | null;
  logoUrl?: string | null;
}


export interface StickerDto {
  id: number;
  albumId?: number | null;
  name?: string | null;
  imageUrl?: string | null;
  thumbUrl?: string | null;
  width?: number | null;
  height?: number | null;
}


export interface CustomStickerDto {
  id: number;
  stickerId?: number | null;
  albumId?: number | null;
  name?: string | null;
  imageUrl?: string | null;
  thumbUrl?: string | null;
  width?: number | null;
  height?: number | null;
}

export async function getStickerAlbumsApi(): Promise<ApiResponse<StickerAlbumDto[]>> {
  return httpGet<StickerAlbumDto[]>('sticker/albums');
}

export async function getStickersByAlbumApi(albumId: number): Promise<ApiResponse<StickerDto[]>> {
  return httpGet<StickerDto[]>('sticker/stickers/' + String(albumId));
}

export async function searchStickersApi(name: string): Promise<ApiResponse<StickerDto[]>> {
  const encoded = encodeURIComponent(name);
  return httpGet<StickerDto[]>('sticker/stickers/search?name=' + encoded);
}

export async function getCustomStickersApi(): Promise<ApiResponse<CustomStickerDto[]>> {
  return httpGet<CustomStickerDto[]>('sticker/custom/list');
}
