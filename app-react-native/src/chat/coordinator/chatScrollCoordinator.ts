import type { Message } from '../../types';

const BOTTOM_THRESHOLD = 50;

export function isAtBottomByOffset(offsetY: number): boolean {
  return offsetY <= BOTTOM_THRESHOLD;
}

export function buildMessageStableKey(message: Message, fallbackIndex: number): string {
  if (message.id != null && message.id > 0) {
    return `id_${message.id}`;
  }
  return message.tmpId ?? `_${message.sendTime}_${message.sendId}_${fallbackIndex}`;
}

export function dedupeMessages(messages: Message[]): Message[] {
  const seen = new Set<string>();
  return messages.filter((message, index) => {
    const key = buildMessageStableKey(message, index);
    if (seen.has(key)) {
      return false;
    }
    seen.add(key);
    return true;
  });
}

export function toInvertedIndex(totalLength: number, sourceIndex: number): number {
  return Math.max(0, Math.min(totalLength - 1 - sourceIndex, totalLength - 1));
}
