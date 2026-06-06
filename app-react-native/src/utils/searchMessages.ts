function isSearchableMessage(m: Message): boolean {
  return (SEARCHABLE_TYPES as number[]).includes(m.type) && typeof m.content === 'string' && m.content.length > 0;
}

export interface MatchedMessage {
  messageId: number;
  content: string;
  sendTime: number;
  senderName: string;
}

export interface MessageSearchResult {
  chatId: string;
  chatType: number;
  targetId: number;
  showName: string;
  headImage: string | null;
  matchCount: number;
  latestMessage: MatchedMessage;
}

const SEARCH_PAGE_PER_CHAT = 200;

export async function searchMessagesGlobal(
  userId: number,
  chats: Chat[],
  keyword: string,
  limit = 100
): Promise<MessageSearchResult[]> {
  const kw = keyword.trim().toLowerCase();
  if (!kw) return [];

  const matchedByChat = new Map<string, { messages: Message[]; chat: Chat }>();

  await Promise.all(
    chats.map(async (chat) => {
      const messages = await chatDb.getMessages(userId, chat.id, SEARCH_PAGE_PER_CHAT, 0);
      const matched: Message[] = [];
      for (const m of messages) {
        if (!isSearchableMessage(m)) continue;
        const localized = localizedSearchableText(m, userId).toLowerCase();
        const msg = m as Message & { title?: string };
        const title = (typeof msg.title === 'string' ? msg.title : '').toLowerCase();
        if (localized.includes(kw) || title.includes(kw)) {
          matched.push(m);
        }
      }
      if (matched.length > 0) {
        matched.sort((a, b) => (b.sendTime ?? 0) - (a.sendTime ?? 0));
        matchedByChat.set(chat.id, { messages: matched, chat });
      }
    })
  );

  const results: MessageSearchResult[] = [];
  for (const [, { messages, chat }] of matchedByChat) {
    if (results.length >= limit) break;
    const latest = messages[0];
    if (!latest) continue;
    const chatType = chat.type === 'PRIVATE' ? 0 : chat.type === 'GROUP' ? 1 : 0;
    results.push({
      chatId: chat.id,
      chatType,
      targetId: chat.targetId,
      showName: chat.showName ?? chat.id,
      headImage: chat.headImage ?? null,
      matchCount: messages.length,
      latestMessage: {
        messageId: latest.id,
        content: localizedSearchableText(latest, userId),
        sendTime: latest.sendTime ?? 0,
        senderName: latest.senderName ?? '',
      },
    });
  }

  results.sort((a, b) => b.latestMessage.sendTime - a.latestMessage.sendTime);
  return results;
}
