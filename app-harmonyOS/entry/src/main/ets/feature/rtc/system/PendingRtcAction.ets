import Want from '@ohos.app.ability.Want';

export type PendingRtcActionType = '' | 'accept' | 'hangup';

let pendingAction: PendingRtcActionType = '';

export function setPendingRtcActionFromWant(want: Want): void {
  try {
    const p = want.parameters;
    if (p == null) return;
    const a = p['rtcAction'] as string | undefined;
    if (a === 'accept' || a === 'hangup') {
      pendingAction = a;
    }
  } catch {
  }
}

export function takePendingRtcAction(): PendingRtcActionType {
  const a = pendingAction;
  pendingAction = '';
  return a;
}

