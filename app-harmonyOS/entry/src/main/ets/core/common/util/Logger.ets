

let enabled: boolean = false;
let windowStartMs: number = 0;
let windowCount: number = 0;
let droppedInWindow: number = 0;
const WINDOW_MS = 3000;
const MAX_PER_WINDOW = 120;

function allowLog(): boolean {
  const now = Date.now();
  if (windowStartMs === 0 || now - windowStartMs > WINDOW_MS) {
    
    if (droppedInWindow > 0 && enabled) {
      try {
        console.warn(`[Log] dropped=${droppedInWindow} in ${WINDOW_MS}ms (throttled)`);
      } catch {
      }
    }
    windowStartMs = now;
    windowCount = 0;
    droppedInWindow = 0;
  }
  windowCount++;
  if (windowCount > MAX_PER_WINDOW) {
    droppedInWindow++;
    return false;
  }
  return true;
}

export function setLoggerEnabled(value: boolean): void {
  enabled = value;
}

export function isLoggerEnabled(): boolean {
  return enabled;
}

export function log(tag: string, message: string): void {
  if (!enabled) return;
  if (!allowLog()) return;
  
  try {
    console.info(`[${tag}] ${message}`);
  } catch {
  }
}

export function warn(tag: string, message: string): void {
  if (!enabled) return;
  if (!allowLog()) return;
  try {
    console.warn(`[${tag}] ${message}`);
  } catch {
  }
}

export function error(tag: string, message: string): void {
  if (!enabled) return;
  if (!allowLog()) return;
  try {
    console.error(`[${tag}] ${message}`);
  } catch {
  }
}

