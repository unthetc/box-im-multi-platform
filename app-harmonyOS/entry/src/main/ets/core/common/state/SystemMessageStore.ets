
export interface SystemMessageEntry {
  id: number;
  title: string;
  body: string;
  sendTime: number;
  
  rawContent?: string;
}

const systemMessages: SystemMessageEntry[] = [];
type SystemListener = () => void;
const listeners: SystemListener[] = [];

export function appendSystemMessage(entry: SystemMessageEntry): void {
  const exists = systemMessages.some((e: SystemMessageEntry) => e.id === entry.id && entry.id > 0);
  if (exists) {
    return;
  }
  systemMessages.unshift(entry);
  listeners.forEach((cb: SystemListener) => cb());
}

export function getSystemMessages(): SystemMessageEntry[] {
  return systemMessages.slice();
}

export function addSystemMessagesListener(cb: SystemListener): void {
  if (listeners.indexOf(cb) < 0) {
    listeners.push(cb);
  }
}

export function removeSystemMessagesListener(cb: SystemListener): void {
  const i = listeners.indexOf(cb);
  if (i >= 0) {
    listeners.splice(i, 1);
  }
}
