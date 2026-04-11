
import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { getAppContext } from '../AppContextHolder';
import { SelfDestructTimerContract as C } from './SelfDestructTimerContract';

interface INativePreferences {
  get(key: string, defValue: string): Promise<string>;
  put(key: string, value: string): Promise<void>;
  flush(): Promise<void>;
}

export interface SelfDestructState {
  option: number;
  customDays: number;
  expiryMs: number;
}

export class SelfDestructPreferences {
  private static async getPrefs(): Promise<INativePreferences | null> {
    const ctx = getAppContext() as common.Context | null;
    if (ctx == null) {
      return null;
    }
    try {
      const prefs = await dataPreferences.getPreferences(ctx, C.PREF_NAME);
      return prefs as INativePreferences;
    } catch {
      return null;
    }
  }

  static async loadState(): Promise<SelfDestructState> {
    const p = await SelfDestructPreferences.getPrefs();
    if (p == null) {
      return { option: C.OPTION_OFF, customDays: 0, expiryMs: 0 };
    }
    const optStr = await p.get(C.KEY_OPTION, '0');
    const cdStr = await p.get(C.KEY_CUSTOM_DAYS, '0');
    const exStr = await p.get(C.KEY_EXPIRY_MS, '0');
    const option = parseInt(optStr, 10) || 0;
    const customDays = parseInt(cdStr, 10) || 0;
    const expiryMs = parseInt(exStr, 10) || 0;
    return { option: option, customDays: customDays, expiryMs: expiryMs };
  }

  
  static normalizeDays(option: number, customDays: number): number {
    if (option === C.OPTION_OFF) {
      return 0;
    }
    if (option === C.OPTION_DAY) {
      return 1;
    }
    if (option === C.OPTION_WEEK) {
      return 7;
    }
    if (option === C.OPTION_MONTH) {
      return 30;
    }
    if (option === C.OPTION_CUSTOM) {
      return Math.min(Math.max(customDays, 1), 365);
    }
    return 0;
  }

  
  static async saveState(option: number, customDays: number): Promise<boolean> {
    const p = await SelfDestructPreferences.getPrefs();
    if (p == null) {
      return false;
    }
    const normalizedDays = SelfDestructPreferences.normalizeDays(option, customDays);
    const nowMs = Date.now();
    const expiryMs =
      (option === C.OPTION_OFF || normalizedDays <= 0)
        ? 0
        : nowMs + normalizedDays * 24 * 60 * 60 * 1000;
    await p.put(C.KEY_OPTION, String(option));
    await p.put(C.KEY_CUSTOM_DAYS, String(option === C.OPTION_OFF ? 0 : normalizedDays));
    await p.put(C.KEY_EXPIRY_MS, String(expiryMs));
    await p.flush();
    return true;
  }

  
  static async resetAfterClear(): Promise<void> {
    const p = await SelfDestructPreferences.getPrefs();
    if (p == null) {
      return;
    }
    await p.put(C.KEY_OPTION, String(C.OPTION_OFF));
    await p.put(C.KEY_CUSTOM_DAYS, '0');
    await p.put(C.KEY_EXPIRY_MS, '0');
    await p.flush();
  }
}
