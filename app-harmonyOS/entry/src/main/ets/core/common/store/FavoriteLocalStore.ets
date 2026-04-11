
import dataPreferences from '@ohos.data.preferences';
import { getAppContext } from '../AppContextHolder';
import { TokenManager } from '../manager/TokenManager';
import type { Message } from '../../domain/model/Message';
import { MessageType } from '../constants/MessageConstants';

const PREF_PREFIX = 'boxim_favorites_local_';
const KEY_LIST = 'items';

export interface FavoriteRecord {
  localId: number;
  chatId: string;
  messageId: number;
  sourceMessageType: number;
  preview: string;
  messageContent: string;
  sendTime: number;
  createdAt: number;
}

export interface ChatIdRef {
  id: string;
}

let memoryList: FavoriteRecord[] = [];
let loadedUserId: number = -1;

function prefName(): string {
  return `${PREF_PREFIX}${TokenManager.getUserId()}`;
}

function persistFromMemory(): void {
  const ctx = getAppContext();
  if (ctx == null) {
    return;
  }
  void (async (): Promise<void> => {
    try {
      const p = await dataPreferences.getPreferences(ctx, prefName());
      await p.put(KEY_LIST, JSON.stringify(memoryList));
      await p.flush();
    } catch (_) {
    }
  })();
}

export async function ensureFavoritesLoaded(): Promise<void> {
  const uid = TokenManager.getUserId();
  if (uid <= 0) {
    memoryList = [];
    loadedUserId = -1;
    return;
  }
  if (loadedUserId === uid) {
    return;
  }
  const ctx = getAppContext();
  if (ctx == null) {
    return;
  }
  try {
    const p = await dataPreferences.getPreferences(ctx, prefName());
    const raw = await p.get(KEY_LIST, '') as string;
    if (raw.length > 0) {
      memoryList = JSON.parse(raw) as FavoriteRecord[];
    } else {
      memoryList = [];
    }
    loadedUserId = uid;
  } catch (_) {
    memoryList = [];
    loadedUserId = uid;
  }
}

export function getFavoritesSnapshot(): FavoriteRecord[] {
  return memoryList.slice().sort((a: FavoriteRecord, b: FavoriteRecord) => b.createdAt - a.createdAt);
}

export async function isMessageFavorited(chatId: string, messageId: number): Promise<boolean> {
  await ensureFavoritesLoaded();
  return memoryList.some((r: FavoriteRecord) => r.chatId === chatId && r.messageId === messageId);
}

function nextLocalId(): number {
  let max = 0;
  for (let i = 0; i < memoryList.length; i++) {
    if (memoryList[i].localId > max) {
      max = memoryList[i].localId;
    }
  }
  return max + 1;
}

export async function toggleFavoriteMessage(chat: ChatIdRef, message: Message): Promise<boolean> {
  const uid = TokenManager.getUserId();
  if (uid <= 0 || message.id <= 0) {
    return false;
  }
  await ensureFavoritesLoaded();
  const idx = memoryList.findIndex((r: FavoriteRecord) => r.chatId === chat.id && r.messageId === message.id);
  if (idx >= 0) {
    memoryList.splice(idx, 1);
    persistFromMemory();
    return false;
  }
  const preview = message.type === MessageType.TEXT ? (message.content ?? '') : '';
  const rec: FavoriteRecord = {
    localId: nextLocalId(),
    chatId: chat.id,
    messageId: message.id,
    sourceMessageType: message.type,
    preview: preview,
    messageContent: message.content ?? '',
    sendTime: message.sendTime,
    createdAt: Date.now()
  };
  memoryList.push(rec);
  persistFromMemory();
  return true;
}

export async function removeFavoriteByLocalId(localId: number): Promise<void> {
  await ensureFavoritesLoaded();
  memoryList = memoryList.filter((r: FavoriteRecord) => r.localId !== localId);
  persistFromMemory();
}

export async function removeFavoriteByLocalIds(localIds: number[]): Promise<void> {
  if (localIds.length === 0) {
    return;
  }
  await ensureFavoritesLoaded();
  memoryList = memoryList.filter((r: FavoriteRecord) => {
    for (let i = 0; i < localIds.length; i++) {
      if (localIds[i] === r.localId) {
        return false;
      }
    }
    return true;
  });
  persistFromMemory();
}

export function clearFavoriteStoreMemory(): void {
  memoryList = [];
  loadedUserId = -1;
}
