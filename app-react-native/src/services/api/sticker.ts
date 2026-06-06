import { api } from './request';
import type {
  CustomSticker,
  CustomStickerAddRequest,
  Sticker,
  StickerAlbum,
} from '../../types/sticker';

export function getStickerAlbums() {
  return api.get<StickerAlbum[]>('sticker/albums');
}

export function getStickersByAlbum(albumId: number) {
  return api.get<Sticker[]>(`sticker/stickers/${albumId}`);
}

export function searchStickers(name: string) {
  return api.get<Sticker[]>(
    `sticker/stickers/search?name=${encodeURIComponent(name)}`,
  );
}

export function getCustomStickers() {
  return api.get<CustomSticker[]>('sticker/custom/list');
}

export function addCustomSticker(body: CustomStickerAddRequest) {
  return api.post('sticker/custom/add', body);
}

export function deleteCustomSticker(id: number) {
  return api.delete(`sticker/custom/delete/${id}`);
}

export function topCustomSticker(id: number) {
  return api.put(`sticker/custom/top/${id}`);
}

