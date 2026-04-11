import window from '@ohos.window';
import abilityAccessCtrl from '@ohos.abilityAccessCtrl';
import type common from '@ohos.app.ability.common';
import display from '@ohos.display';
import { getWindowStage } from '../../../core/common/window/WindowStageHolder';

const FLOAT_WINDOW_NAME = 'boxim_call_float_window';
const FLOAT_PAGE_URL = 'feature/rtc/presentation/CallFloatWindowPage';
const DEFAULT_X = 24;
const DEFAULT_Y = 120;
const FLOAT_W = 320;
const FLOAT_H = 56;

let currentWindow: window.Window | null = null;
let isCreating: boolean = false;
let currentX: number = DEFAULT_X;
let currentY: number = DEFAULT_Y;

class FloatPosition {
  x: number;
  y: number;
  constructor(x: number, y: number) {
    this.x = x;
    this.y = y;
  }
}

function clampPosition(x: number, y: number): FloatPosition {
  let nx = x;
  let ny = y;
  try {
    const d = display.getDefaultDisplaySync();
    const maxX = Math.max(0, Math.floor(d.width) - FLOAT_W);
    const maxY = Math.max(0, Math.floor(d.height) - FLOAT_H);
    if (nx < 0) nx = 0;
    if (ny < 0) ny = 0;
    if (nx > maxX) nx = maxX;
    if (ny > maxY) ny = maxY;
  } catch {
    if (nx < 0) nx = 0;
    if (ny < 0) ny = 0;
  }
  return new FloatPosition(Math.floor(nx), Math.floor(ny));
}

async function ensureFloatPermission(ctx: common.UIAbilityContext): Promise<boolean> {
  try {
    const atManager = abilityAccessCtrl.createAtManager();
    const res = await atManager.requestPermissionsFromUser(ctx, ['ohos.permission.SYSTEM_FLOAT_WINDOW']);
    return res && Array.isArray(res.authResults) && res.authResults.length > 0 && res.authResults[0] === 0;
  } catch {
    return false;
  }
}

export async function showCallFloatWindow(ctx: common.UIAbilityContext): Promise<void> {
  if (currentWindow != null || isCreating) {
    try {
      currentWindow?.showWindow();
    } catch {
    }
    return;
  }

  const granted = await ensureFloatPermission(ctx);
  if (!granted) {
    return;
  }

  const stage = getWindowStage();
  if (stage == null) {
    return;
  }

  isCreating = true;
  try {
    const w = await stage.createSubWindow(FLOAT_WINDOW_NAME);
    currentWindow = w;
    await w.setUIContent(FLOAT_PAGE_URL);
    await w.setWindowBackgroundColor('#00000000');
    await w.setWindowTouchable(true);
    await w.resize(FLOAT_W, FLOAT_H);
    const p = clampPosition(currentX, currentY);
    currentX = p.x;
    currentY = p.y;
    await w.moveWindowTo(currentX, currentY);
    await w.showWindow();
  } catch {
    try {
      if (currentWindow) {
        await currentWindow.destroyWindow();
      }
    } catch {
    }
    currentWindow = null;
  } finally {
    isCreating = false;
  }
}

export async function hideCallFloatWindow(): Promise<void> {
  const w = currentWindow;
  currentWindow = null;
  if (!w) return;
  try {
    await w.destroyWindow();
  } catch {
  }
}

export async function moveCallFloatWindowBy(dx: number, dy: number): Promise<void> {
  const w = currentWindow;
  if (!w) return;
  const p = clampPosition(currentX + dx, currentY + dy);
  try {
    await w.moveWindowTo(p.x, p.y);
    currentX = p.x;
    currentY = p.y;
  } catch {
  }
}

export async function snapCallFloatWindowToEdge(): Promise<void> {
  const w = currentWindow;
  if (!w) return;
  try {
    const d = display.getDefaultDisplaySync();
    const maxX = Math.max(0, Math.floor(d.width) - FLOAT_W);
    const targetX = currentX <= maxX / 2 ? 0 : maxX;
    const p = clampPosition(targetX, currentY);
    await w.moveWindowTo(p.x, p.y);
    currentX = p.x;
    currentY = p.y;
  } catch {
  }
}


