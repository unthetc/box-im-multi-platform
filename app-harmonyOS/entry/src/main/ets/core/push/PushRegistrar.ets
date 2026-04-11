
import { TokenManager } from '../common/manager/TokenManager';
import { isApiSuccess } from '../network/model/ApiResponse';
import { reportCidApi, removeCidApi } from './PushApi';
import { PendingPushCidStore } from '../common/push/PendingPushCidStore';

async function onPushTokenReceived(token: string): Promise<void> {
  const t = token.trim();
  if (t.length === 0) {
    return;
  }
  await PendingPushCidStore.savePending(t);
  if (!TokenManager.isLoggedIn()) {
    return;
  }
  const res = await reportCidApi(t);
  if (isApiSuccess(res)) {
    await PendingPushCidStore.clearPending();
  }
}


export function registerPushWhenReady(): void {
  tryPushTokenReportBestEffort();
}

function tryPushTokenReportBestEffort(): void {
  void (async (): Promise<void> => {
    const token = await fetchHarmonyPushTokenIfAvailable();
    if (token == null || token.length === 0) {
      return;
    }
    await onPushTokenReceived(token);
  })();
}

async function fetchHarmonyPushTokenIfAvailable(): Promise<string | null> {
  
  
  return null;
}


export function syncPushCidAfterLogin(): void {
  void (async (): Promise<void> => {
    const cid = await PendingPushCidStore.peekPending();
    if (cid == null || cid.length === 0) {
      return;
    }
    if (!TokenManager.isLoggedIn()) {
      return;
    }
    const res = await reportCidApi(cid);
    if (isApiSuccess(res)) {
      await PendingPushCidStore.clearPending();
    }
  })();
}


export async function removePushCidOnLogoutAsync(): Promise<void> {
  try {
    if (TokenManager.isLoggedIn()) {
      await removeCidApi();
    }
  } catch (_e) {
  }
  try {
    await PendingPushCidStore.clearPending();
  } catch (_e) {
  }
}
