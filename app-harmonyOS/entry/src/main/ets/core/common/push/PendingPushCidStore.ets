
import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { getAppContext } from '../AppContextHolder';

const PREF_NAME = 'boxim_push_pending';
const KEY_PENDING_CID = 'pending_cid';

interface INativePreferences {
  get(key: string, defValue: string): Promise<string>;
  put(key: string, value: string): Promise<void>;
  flush(): Promise<void>;
}

async function getStore(): Promise<INativePreferences | null> {
  const ctx = getAppContext() as common.Context | null;
  if (ctx == null) {
    return null;
  }
  try {
    const prefs = await dataPreferences.getPreferences(ctx, PREF_NAME);
    return prefs as INativePreferences;
  } catch {
    return null;
  }
}

export class PendingPushCidStore {
  static async savePending(cid: string): Promise<void> {
    const v = cid.trim();
    if (v.length === 0) {
      return;
    }
    const p = await getStore();
    if (p == null) {
      return;
    }
    await p.put(KEY_PENDING_CID, v);
    await p.flush();
  }

  static async peekPending(): Promise<string | null> {
    const p = await getStore();
    if (p == null) {
      return null;
    }
    const s = await p.get(KEY_PENDING_CID, '');
    const t = s.trim();
    return t.length > 0 ? t : null;
  }

  static async clearPending(): Promise<void> {
    const p = await getStore();
    if (p == null) {
      return;
    }
    await p.put(KEY_PENDING_CID, '');
    await p.flush();
  }
}
