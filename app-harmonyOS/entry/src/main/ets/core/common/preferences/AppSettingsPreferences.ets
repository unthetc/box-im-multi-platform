
import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { getAppContext } from '../AppContextHolder';

const PREF_NAME = 'boxim_app_settings';
const KEY_TEEN_MODE = 'teen_mode_enabled';
const KEY_APP_LANGUAGE = 'app_language';
const KEY_TRANSLATE_MODEL = 'translate_model';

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

export class AppSettingsPreferences {
  static async getTeenModeEnabled(): Promise<boolean> {
    const p = await getStore();
    if (p == null) {
      return false;
    }
    const v = await p.get(KEY_TEEN_MODE, '0');
    return v === '1';
  }

  static async setTeenModeEnabled(value: boolean): Promise<void> {
    const p = await getStore();
    if (p == null) {
      return;
    }
    await p.put(KEY_TEEN_MODE, value ? '1' : '0');
    await p.flush();
  }

  
  static async getAppLanguageTag(): Promise<string> {
    const p = await getStore();
    if (p == null) {
      return '';
    }
    return await p.get(KEY_APP_LANGUAGE, '');
  }

  static async setAppLanguageTag(tag: string): Promise<void> {
    const p = await getStore();
    if (p == null) {
      return;
    }
    await p.put(KEY_APP_LANGUAGE, tag);
    await p.flush();
  }

  static async getTranslateModelKey(): Promise<string> {
    const p = await getStore();
    if (p == null) {
      return '';
    }
    return await p.get(KEY_TRANSLATE_MODEL, '');
  }

  static async setTranslateModelKey(key: string): Promise<void> {
    const p = await getStore();
    if (p == null) {
      return;
    }
    await p.put(KEY_TRANSLATE_MODEL, key);
    await p.flush();
  }
}
