
import common from '@ohos.app.ability.common';

let appContext: common.Context | null = null;

export function setAppContext(ctx: common.Context): void {
  appContext = ctx;
}

export function getAppContext(): common.Context | null {
  return appContext;
}
