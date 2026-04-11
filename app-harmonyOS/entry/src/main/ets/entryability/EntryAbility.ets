import UIAbility from '@ohos.app.ability.UIAbility';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import common from '@ohos.app.ability.common';
import dataPreferences from '@ohos.data.preferences';
import relationalStore from '@ohos.data.relationalStore';
import { BoxImDatabase } from '../core/database/BoxImDatabase';
import { registerPushWhenReady } from '../core/push/PushRegistrar';
import { evictOverLimit } from '../core/common/cache/FileCacheRegistry';
import { runMessageRetentionIfNeeded } from '../core/common/schedule/MessageRetentionScheduler';
import type { IRdbStore, IRdbStoreFactory, IRdbConfig } from '../core/database/BoxImDatabase';
import { TokenManager, type IPreferencesModule, type IPreferencesStore } from '../core/common/manager/TokenManager';
import { setAppContext } from '../core/common/AppContextHolder';
import { setPendingNavigationFromPush } from '../core/common/push/PendingPushNavigation';
import { setWindowStage } from '../core/common/window/WindowStageHolder';
import { setIsForeground } from '../core/common/state/AppLifecycleStore';
import { setPendingRtcActionFromWant } from '../feature/rtc/system/PendingRtcAction';
import { log, setLoggerEnabled } from '../core/common/util/Logger';

type JsonValue = string | number | boolean | null;

function extractPushNavigationFromWant(want: Want): void {
  try {
    const p = want.parameters;
    if (p == null) {
      return;
    }
    
    const rawChatId = (p['chatId'] ?? p['chat_id'] ?? p['cid']) as string | number | undefined;
    let cid = '';
    if (typeof rawChatId === 'string') cid = rawChatId.trim();
    else if (typeof rawChatId === 'number' && !isNaN(rawChatId)) cid = String(rawChatId);

    const midRaw = (p['messageId'] ?? p['message_id'] ?? p['mid']) as number | string | undefined;
    let mid = 0;
    if (typeof midRaw === 'number' && !isNaN(midRaw)) {
      mid = midRaw;
    } else if (typeof midRaw === 'string') {
      const n = parseInt(midRaw, 10);
      if (!isNaN(n)) {
        mid = n;
      }
    }

    
    if (cid.length === 0) {
      const custom = (p['customData'] ?? p['data']) as string | undefined;
      if (typeof custom === 'string' && custom.length > 0) {
        try {
          const obj = JSON.parse(custom) as Record<string, JsonValue>;
          const c2 = obj['chatId'] ?? obj['chat_id'] ?? obj['cid'];
          if (typeof c2 === 'string') cid = c2.trim();
          else if (typeof c2 === 'number' && !isNaN(c2)) cid = String(c2);
          const m2 = obj['messageId'] ?? obj['message_id'] ?? obj['mid'];
          if (typeof m2 === 'number' && !isNaN(m2)) mid = m2;
          else if (typeof m2 === 'string') {
            const n2 = parseInt(m2, 10);
            if (!isNaN(n2)) mid = n2;
          }
        } catch {
        }
      }
    }
    if (cid != null && typeof cid === 'string' && cid.length > 0) {
      setPendingNavigationFromPush(cid, mid);
    }
  } catch {
  }
}

class RdbFactoryImpl implements IRdbStoreFactory {
  getRdbStore(ctx: common.BaseContext, config: IRdbConfig): Promise<IRdbStore> {
    return new Promise((resolve, reject) => {
      relationalStore.getRdbStore(ctx as common.BaseContext, config, (err: Error, value: object) => {
        if (err != null) {
          reject(err);
        } else {
          resolve(value as IRdbStore);
        }
      });
    });
  }
}

interface INativePreferences {
  get(key: string, defValue: string): Promise<string>;
  put(key: string, value: string): Promise<void>;
  flush(): Promise<void>;
}

class PrefsModuleAdapter implements IPreferencesModule {
  async getPreferences(ctx: common.Context, name: string): Promise<IPreferencesStore> {
    try {
      const prefs = await dataPreferences.getPreferences(ctx as common.Context, name);
      return new PreferencesStoreAdapter(prefs as INativePreferences);
    } catch (_e) {
      throw new Error('getPreferences failed');
    }
  }
}

class PreferencesStoreAdapter implements IPreferencesStore {
  private prefs: INativePreferences;
  constructor(prefs: INativePreferences) {
    this.prefs = prefs;
  }
  get(key: string, def: string): Promise<string> {
    return this.prefs.get(key, def);
  }
  put(key: string, value: string): Promise<void> {
    return this.prefs.put(key, value);
  }
  flush(): Promise<void> {
    return this.prefs.flush();
  }
}

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, _launchParam: object): void {
    try {
      
      setLoggerEnabled(true);
      log('App', 'EntryAbility.onCreate');
      extractPushNavigationFromWant(want);
      setPendingRtcActionFromWant(want);
      TokenManager.setPreferences(new PrefsModuleAdapter());
      BoxImDatabase.setRelationalStore(new RdbFactoryImpl());
      if (this.context) {
        setAppContext(this.context);
        BoxImDatabase.setContext(this.context);
        TokenManager.setContext(this.context);
        void BoxImDatabase.init();
        void TokenManager.loadFromPreferences().then(() => {
          log('Auth', `prefsLoaded loggedIn=${TokenManager.isLoggedIn()} uid=${TokenManager.getUserId()}`);
          registerPushWhenReady();
        });
      }
    } catch (_) {
    }
  }

  onNewWant(want: Want, _launchParam: object): void {
    extractPushNavigationFromWant(want);
    setPendingRtcActionFromWant(want);
  }

  onDestroy(): void {
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    setWindowStage(windowStage);
    windowStage.loadContent('pages/SplashPage', (err, data) => {
      if (err.code) {
        return;
      }
    });
  }

  onWindowStageDestroy(): void {
  }

  onForeground(): void {
    setIsForeground(true);
    evictOverLimit();
    runMessageRetentionIfNeeded();
  }

  onBackground(): void {
    setIsForeground(false);
  }
}
