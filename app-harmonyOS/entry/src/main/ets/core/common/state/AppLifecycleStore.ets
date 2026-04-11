type ForegroundListener = (isForeground: boolean) => void;

let isForeground: boolean = true;
const listeners: ForegroundListener[] = [];

export function getIsForeground(): boolean {
  return isForeground;
}

export function setIsForeground(value: boolean): void {
  if (isForeground === value) return;
  isForeground = value;
  listeners.forEach((cb: ForegroundListener) => cb(isForeground));
}

export function addForegroundListener(cb: ForegroundListener): void {
  if (listeners.indexOf(cb) < 0) listeners.push(cb);
}

export function removeForegroundListener(cb: ForegroundListener): void {
  const i = listeners.indexOf(cb);
  if (i >= 0) listeners.splice(i, 1);
}

