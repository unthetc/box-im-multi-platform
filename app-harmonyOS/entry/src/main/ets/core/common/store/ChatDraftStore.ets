
import dataPreferences from '@ohos.data.preferences';
import { getAppContext } from '../AppContextHolder';
import { TokenManager } from '../manager/TokenManager';

const PREF_PREFIX = 'boxim_chat_drafts_';
const KEY_MAP = 'draft_map';

let memoryMap: Record<string, string> = {};
let loadedUserId: number = -1;

function prefName(): string {
  return `${PREF_PREFIX}${TokenManager.getUserId()}`;
}

export async function ensureChatDraftsLoaded(): Promise<void> {
  const uid = TokenManager.getUserId();
  if (uid <= 0) {
    memoryMap = {};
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
    const raw = await p.get(KEY_MAP, '') as string;
    if (raw.length > 0) {
      memoryMap = JSON.parse(raw) as Record<string, string>;
    } else {
      memoryMap = {};
    }
    loadedUserId = uid;
  } catch (_) {
    memoryMap = {};
    loadedUserId = uid;
  }
}

export function getChatDraftSync(chatId: string): string {
  return memoryMap[chatId] ?? '';
}

export async function saveChatDraft(chatId: string, text: string): Promise<void> {
  const uid = TokenManager.getUserId();
  if (uid <= 0) {
    return;
  }
  await ensureChatDraftsLoaded();
  const t = text.trim();
  if (t.length === 0) {
    const next: Record<string, string> = {};
    const keys = Object.keys(memoryMap);
    for (let i = 0; i < keys.length; i++) {
      const k = keys[i];
      if (k !== chatId) {
        next[k] = memoryMap[k];
      }
    }
    memoryMap = next;
  } else {
    memoryMap[chatId] = text;
  }
  const ctx = getAppContext();
  if (ctx == null) {
    return;
  }
  try {
    const p = await dataPreferences.getPreferences(ctx, prefName());
    await p.put(KEY_MAP, JSON.stringify(memoryMap));
    await p.flush();
  } catch (_) {
  }
}

export function clearChatDraftStoreMemory(): void {
  memoryMap = {};
  loadedUserId = -1;
}
