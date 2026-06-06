import { MESSAGE_TYPE } from '../constants/enums';
import type { Message } from '../types';

    const obj = JSON.parse(rawContent) as { messages?: unknown[] };
    if (!Array.isArray(obj.messages)) return rawContent;
    const ids: number[] = [];
    for (const item of obj.messages) {
      if (item != null && typeof item === 'object' && 'id' in item) {
        const id = Number((item as { id?: number }).id);
        if (Number.isFinite(id)) ids.push(id);
      } else if (typeof item === 'number') ids.push(item);
    }
    return JSON.stringify({ ...obj, messages: ids });
  } catch {
    return rawContent;
  }
}

export interface BuildMergeForwardOptions {
  chatTitle: string;
  chatType: 'PRIVATE' | 'GROUP';
}

export function buildMergeForwardContent(
  messages: Message[],
  options: BuildMergeForwardOptions,
  resolveSender: (m: Message) => { nick: string; head: string },
): string {
  const sorted = [...messages]
    .filter(m => m.id != null && m.id > 0)
    .sort((a, b) => (a.id ?? 0) - (b.id ?? 0));
  const inner = sorted.map(msg => {
    let content = msg.content ?? '';
    if (msg.type === MESSAGE_TYPE.MERGE_FORWARD) {
      content = shrinkNestedMergeContent(content);
    }
    const { nick, head } = resolveSender(msg);
    return {
      id: msg.id,
      type: msg.type,
      sendId: msg.sendId,
      sendNickName: nick,
      sendHeadImage: head,
      sendTime: msg.sendTime,
      content,
    };
  });
  return JSON.stringify({
    messages: inner,
    title: options.chatTitle,
    chatType: options.chatType,
  });
}
