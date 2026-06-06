const LISTENERS: Map<string, Set<(message: Message) => void>> = new Map();
const UPDATE_LISTENERS: Map<string, Set<(idOrTmpId: number | string, changes: Partial<Message>) => void>> = new Map();
const CLEAR_LISTENERS: Map<string, Set<() => void>> = new Map();

export function subscribeMessage(chatId: string, onMessage: (message: Message) => void): () => void {
  if (!LISTENERS.has(chatId)) LISTENERS.set(chatId, new Set());
  LISTENERS.get(chatId)!.add(onMessage);
  return () => {
    LISTENERS.get(chatId)?.delete(onMessage);
  };
}

export function emitMessage(chatId: string, message: Message): void {
  LISTENERS.get(chatId)?.forEach((cb) => cb(message));
}

export function subscribeMessageUpdate(
  chatId: string,
  onUpdate: (idOrTmpId: number | string, changes: Partial<Message>) => void,
): () => void {
  if (!UPDATE_LISTENERS.has(chatId)) UPDATE_LISTENERS.set(chatId, new Set());
  UPDATE_LISTENERS.get(chatId)!.add(onUpdate);
  return () => {
    UPDATE_LISTENERS.get(chatId)?.delete(onUpdate);
  };
}

export function emitMessageUpdate(
  chatId: string,
  idOrTmpId: number | string,
  changes: Partial<Message>,
): void {
  UPDATE_LISTENERS.get(chatId)?.forEach((cb) => cb(idOrTmpId, changes));
}

export function subscribeClearMessages => void): => void { */  if (!CLEAR_LISTENERS.has(chatId)) CLEAR_LISTENERS.set(chatId, new Set());
  CLEAR_LISTENERS.get(chatId)!.add(onClear);
  return () => {
    CLEAR_LISTENERS.get(chatId)?.delete(onClear);
  };
}

export function emitClearMessages: void { */  CLEAR_LISTENERS.get(chatId)?.forEach((cb) => cb());
}
