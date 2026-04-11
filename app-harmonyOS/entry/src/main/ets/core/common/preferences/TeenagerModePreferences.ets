
import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { getAppContext } from '../AppContextHolder';
import { TokenManager } from '../manager/TokenManager';

const PREF_NAME = 'teenager_mode';

interface INativePreferences {
  get(key: string, defValue: string): Promise<string>;
  put(key: string, value: string): Promise<void>;
  flush(): Promise<void>;
}

function storageBaseKey(): string {
  return `chats-app-${TokenManager.getUserId()}-teenagerMode`;
}

async function getStore(): Promise<INativePreferences | null> {
  const ctx = getAppContext() as common.Context | null;
  if (ctx == null) {
    return null;
  }
  try {
    const p = await dataPreferences.getPreferences(ctx, PREF_NAME);
    return p as INativePreferences;
  } catch {
    return null;
  }
}

export class TeenagerModePreferences {
  static async isEnabled(): Promise<boolean> {
    const p = await getStore();
    if (p == null) {
      return false;
    }
    const k = `${storageBaseKey()}_enabled`;
    const v = await p.get(k, '0');
    return v === '1';
  }

  static async getSavedPassword(): Promise<string> {
    const p = await getStore();
    if (p == null) {
      return '';
    }
    const k = `${storageBaseKey()}_password`;
    return await p.get(k, '');
  }

  static async setEnabledWithPassword(password: string): Promise<void> {
    const p = await getStore();
    if (p == null) {
      return;
    }
    const base = storageBaseKey();
    await p.put(`${base}_enabled`, '1');
    await p.put(`${base}_password`, password);
    await p.flush();
  }

  static async disableAndClearPassword(): Promise<void> {
    const p = await getStore();
    if (p == null) {
      return;
    }
    const base = storageBaseKey();
    await p.put(`${base}_enabled`, '0');
    await p.put(`${base}_password`, '');
    await p.flush();
  }
}
