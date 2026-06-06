const PAGE_SIZE = 50;

function injectTimeTips(messages: Message[], chatId: string): Message[] {
  if (messages.length === 0) return messages;
  // 先按时间正序注入 TIP_TIME，再整体反转为倒序，保证与各端“数据倒序 + inverted/ reverseLayout” 的渲染策略一致，新消息仍然在底部
  const sorted = [...messages].sort((a, b) => (a.sendTime ?? 0) - (b.sendTime ?? 0));
  const result: Message[] = [];
  let lastTimeTip = 0;
  const INTERVAL_MS = 10 * 60 * 1000;
  for (const m of sorted) {
    if (m.type === MESSAGE_TYPE.TIP_TIME || m.type === MESSAGE_TYPE.TIP_TEXT) {
      if (m.type === MESSAGE_TYPE.TIP_TIME) lastTimeTip = m.sendTime ?? 0;
      result.push(m);
      continue;
    }
    if (m.type === MESSAGE_TYPE.SYSTEM_MESSAGE) {
      result.push(m);
      continue;
    }
    const t = m.sendTime ?? 0;
    if (t > 0 && t - lastTimeTip > INTERVAL_MS) {
      result.push({
        id: -t,
        chatId,
        sendId: 0,
        type: MESSAGE_TYPE.TIP_TIME,
        content: '',
        sendTime: t,
        status: 0,
        selfSend: false,
      });
      lastTimeTip = t;
    }
    result.push(m);
  }
  // 输入/输出都为时间正序，最终翻转为倒序，配合 ChatBoxScreen 的 inverted FlatList 使用
  return result.slice().reverse();
}

function dedupeMessageList(messages: Message[]): Message[] {
  const seen = new Set<string>();
  return messages.filter((message, index) => {
    const key =
      message.id != null && message.id > 0
        ? `id_${message.id}`
        : message.tmpId ?? `tmp_${message.sendTime}_${message.sendId}_${index}`;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

export interface UseChatMessagesResult {
  messages: Message[];
  loading: boolean;
  hasMore: boolean;
  loadMore: () => Promise<void>;
export function useChatMessages(
  chatId: string | null,
  userId: number | null,
  const [messages, setMessages] = useState<Message[]>([]);
  const [loading, setLoading] = useState(true);
  const [hasMore, setHasMore] = useState(true);
  const offsetRef = useRef(0);
  const mountedRef = useRef(true);
  const usedAroundRef = useRef(false);
  const messagesRef = useRef<Message[]>([]);
  messagesRef.current = messages;

  const loadMore = useCallback(async () => {
    if (!userId || !chatId || loading || !hasMore) return;
    setLoading(true);
    const list = messagesRef.current;
    const times = list.map((m) => m.sendTime ?? 0).filter((t) => t > 0);
    const minTime = times.length > 0 ? Math.min(...times) : 0;
    const older = await chatDb.getMessagesBeforeTime(userId, chatId, minTime, PAGE_SIZE);
    if (!mountedRef.current) return;
    setMessages((prev) => {
      const byKey = (m: Message) => m.id ?? m.tmpId ?? m.seqNo ?? m.sendTime;
      const seen = new Set(prev.map(byKey));
      const added = older.filter((m) => !seen.has(byKey(m)));
      return injectTimeTips([...added, ...prev], chatId);
    });
    setHasMore(older.length >= PAGE_SIZE);
    setLoading(false);
  }, [userId, chatId, loading, hasMore]);

  const refresh = useCallback(async () => {
    if (!userId || !chatId) return;
    setLoading(true);
    const list = await chatDb.getLatestMessages(userId, chatId, PAGE_SIZE);
    if (!mountedRef.current) return;
    setMessages(injectTimeTips(list, chatId));
    setHasMore(list.length >= PAGE_SIZE);
    setLoading(false);
  }, [userId, chatId]);

  useEffect(() => {
    mountedRef.current = true;
    if (!chatId || userId == null) {
      setMessages([]);
      setLoading(false);
      setHasMore(false);
      usedAroundRef.current = false;
      return;
    }
    setLoading(true);
    offsetRef.current = 0;
    const targetId = initialTargetMessageId ?? 0;
    if (targetId > 0) {
      usedAroundRef.current = true;
      chatDb.getMessagesAroundMessage(userId, chatId, targetId, PAGE_SIZE >> 1).then((list) => {
        if (!mountedRef.current) return;
        setMessages(injectTimeTips(list, chatId));
        setHasMore(true);
        setLoading(false);
      });
    } else {
      usedAroundRef.current = false;
      chatDb.getLatestMessages(userId, chatId, PAGE_SIZE).then((list) => {
        if (!mountedRef.current) return;
        setMessages(injectTimeTips(list, chatId));
        setHasMore(list.length >= PAGE_SIZE);
        setLoading(false);
      });
    }

    const unsubMsg = subscribeMessage(chatId, (message) => {
      if (!mountedRef.current) return;
      setMessages((prev) => {
        const matchById = (m: Message) =>
          message.id != null && m.id === message.id;
        const matchByTmpId = (m: Message) =>
          message.tmpId != null && m.tmpId === message.tmpId;
        const matchBySeqNo = (m: Message) =>
          message.seqNo != null && m.seqNo === message.seqNo;
        // 服务器回显带 id 但不带 tmpId；sendTime 可能为秒或毫秒，做容错
        const sendTimeEqual = (a: number | undefined, b: number | undefined) => {
          const t1 = a ?? 0;
          const t2 = b ?? 0;
          if (t1 === t2) return true;
          const diff = Math.abs(t1 - t2);
          if (diff < 2000) return true; // 2s 内视为


          if (diff < 2e12 && (t1 < 1e12 || t2 < 1e12)) {
            const [s, ms] = t1 < 1e12 ? [t1, t2] : [t2, t1];
            return Math.abs(ms - s * 1000) < 2000; // 秒 vs 毫秒


          }
          return false;
        };
        const matchByEcho = (m: Message) =>
          message.id != null &&
          message.id > 0 &&
          m.id === 0 &&
          sendTimeEqual(m.sendTime, message.sendTime) &&
          m.sendId === message.sendId &&
          m.selfSend === message.selfSend;

        const existsInPrev = prev.some(
          (m) => matchById(m) || matchByTmpId(m) || matchBySeqNo(m) || matchByEcho(m)
        );
        // 防止
        const existsInRef =
          (message.id != null &&
            message.id > 0 &&
            messagesRef.current.some((m) => m.id === message.id)) ||
          (message.tmpId != null &&
            messagesRef.current.some((m) => m.tmpId === message.tmpId));
        const exists = existsInPrev || existsInRef;

        if (exists) {
          const next = prev.map((m) =>
            matchById(m) || matchByTmpId(m) || matchBySeqNo(m) || matchByEcho(m)
              ? {
                  ...m,
                  ...message,
                  status: normalizeMessageStatusTransition(m.status, message.status) ?? m.status,
                }
              : m
          );
          messagesRef.current = next;
          return next;
        }
        const next = injectTimeTips([...prev, message], chatId);
        messagesRef.current = next;
        return next;
      });
    });

    const unsubUpdate = subscribeMessageUpdate(chatId, (idOrTmpId, changes) => {
      if (!mountedRef.current) return;
      setMessages((prev) => {
        const next = prev.map((m) => {
          const match =
            typeof idOrTmpId === 'number' ? m.id === idOrTmpId : m.tmpId === idOrTmpId;
          if (!match) return m;
          return {
            ...m,
            ...changes,
            status: normalizeMessageStatusTransition(m.status, changes.status) ?? m.status,
          };
        });
        return dedupeMessageList(next);
      });
    });

    const unsubClear = subscribeClearMessages(chatId, () => {
      if (!mountedRef.current) return;
      // DB 已清空时，立即清空当前会话的内存消息列表
      setMessages([]);
      messagesRef.current = [];
      offsetRef.current = 0;
      setHasMore(false);
    });

    return () => {
      mountedRef.current = false;
      unsubMsg();
      unsubUpdate();
      unsubClear();
    };
  }, [chatId, userId, initialTargetMessageId]);

  const prependMessage = useCallback(
    (message: Message) => {
      if (!chatId) return;
      setMessages((prev) => {
        const exists = prev.some(
          (m) =>
            (message.tmpId && m.tmpId === message.tmpId) ||
            (message.id != null && m.id === message.id)
        );
        if (exists)
          return injectTimeTips(
            prev.map((m) => (m.tmpId === message.tmpId || m.id === message.id ? { ...m, ...message } : m)),
            chatId
          );
        return injectTimeTips([...prev, message], chatId);
      });
    },
    [chatId]
  );

  const replaceMessage = useCallback((idOrTmpId: number | string, updates: Partial<Message>) => {
    setMessages((prev) => {
      const next = prev.map((m) => {
        const match =
          typeof idOrTmpId === 'number' ? m.id === idOrTmpId : m.tmpId === idOrTmpId;
        if (!match) return m;
        return {
          ...m,
          ...updates,
          status: normalizeMessageStatusTransition(m.status, updates.status) ?? m.status,
        };
      });
      return dedupeMessageList(next);
    });
  }, []);

  const removeMessage = useCallback((idOrTmpId: number | string) => {
    setMessages((prev) =>
      prev.filter((m) =>
        typeof idOrTmpId === 'number' ? m.id !== idOrTmpId : m.tmpId !== idOrTmpId
      )
    );
  }, []);

  return {
    messages,
    loading,
    hasMore,
    loadMore,
    refresh,
    prependMessage,
    replaceMessage,
    removeMessage,
  };
}

