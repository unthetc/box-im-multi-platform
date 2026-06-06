interface RawMessage {
  id?: number;
  sendId?: number;
  recvId?: number;
  groupId?: number;
  type?: number;
  content?: string;
  sendTime?: number;
  status?: number;
  sendNickName?: string;
  sendHeadImage?: string | null;
  atUserIds?: number[] | string;
  readedCount?: number;
  receipt?: boolean;
  receiptOk?: boolean;
  quoteMessageId?: number;
  quoteMessage?: {
    id?: number;
    sendId?: number;
    type?: number;
    content?: string;
    status?: number;
    sendNickName?: string;
    sendHeadImage?: string | null;
  };
  seqNo?: number;
  title?: string;
  coverUrl?: string;
  intro?: string;
  [key: string]: unknown;
}

function toMessage(
  raw: RawMessage,
  selfSend: boolean,
  chatId: string,
): Message {
  const quote = parseQuoteMessage(raw.quoteMessage);
  const normalizedStatus =
    normalizeMessageStatusTransition(
      selfSend ? MESSAGE_STATUS.SENDING : MESSAGE_STATUS.PENDING,
      raw.status ?? MESSAGE_STATUS.PENDING,
    ) ?? MESSAGE_STATUS.PENDING;
  return {
    id: raw.id ?? 0,
    chatId,
    sendId: raw.sendId ?? 0,
    recvId: raw.recvId ?? undefined,
    groupId: raw.groupId ?? undefined,
    type: raw.type ?? MESSAGE_TYPE.TEXT,
    content: raw.content ?? '',
    sendTime: raw.sendTime ?? Date.now(),
    status: normalizedStatus,
    selfSend,
    senderName: raw.sendNickName ?? undefined,
    senderAvatar: raw.sendHeadImage ?? undefined,
    readedCount: raw.readedCount,
    receipt: raw.receipt,
    receiptOk: raw.receiptOk,
    quoteMessageId: raw.quoteMessageId ?? undefined,
    quoteMessage: quote ?? undefined,
    atUserIds: Array.isArray(raw.atUserIds)
      ? raw.atUserIds.join(',')
      : raw.atUserIds,
    seqNo: raw.seqNo,
    title: raw.title,
    coverUrl: raw.coverUrl,
    intro: raw.intro,
  };
}

export function InitData({ children }: { children: React.ReactNode }) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const user = useAppSelector(s => s.auth.user);
  const loading = useAppSelector(s => s.chat.loading);

  const privateBuffer = useRef<RawMessage[]>([]);
  const groupBuffer = useRef<RawMessage[]>([]);
  const systemBuffer = useRef<RawMessage[]>([]);
  const loadingRef = useRef(false);
  const saveTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const wsReauthRef = useRef(false);
  loadingRef.current = loading;

  const [foregroundKey, setForegroundKey] = useState(0);
  useEffect(() => {
    const sub = AppState.addEventListener(
      'change',
      (nextState: AppStateStatus) => {
        if (nextState === 'active') setForegroundKey(k => k + 1);
      },
    );
    return () => sub.remove();
  }, []);

/**
 /**
  /**
   /**
    /**
     /**
      * 因为 handler 在 WS 回调闭包中，直接用 selector 会过时
      * 所以在 dispatch 之外使用 store.getState
      * 为避免循环依赖，这里通过 ref 持有 getState
      */
const getStateRef = useRef<() => RootState>(() => ({} as RootState));

  useEffect(() => {
    // line @typescript-eslint/no-var-requires
    const { store } = require('./store');
    getStateRef.current = store.getState as () => RootState;
  }, []);

  useEffect(() => {
    if (!user) {
      dispatch(clearChat());
      chatDb.close();
      return;
    }
    const userId = user.id;
    let cancelled = false;
    dispatch(loadRequests());
    (async () => {
      await dispatch(loadSystemConfig());
      if (cancelled) return;
      await dispatch(loadFromStorage(userId));
      if (cancelled) return;
      await Promise.all([dispatch(loadFriends()), dispatch(loadGroups())]);
      if (cancelled) return;
      await dispatch(reconcileChatsWithContacts());
      if (cancelled) return;
      const { store } = require('./store');
      const st = store.getState().chat;
      await dispatch(saveToStorage({ userId, state: st }));
    })().catch(() => {});
    return () => {
      cancelled = true;
    };
  }, [dispatch, user]);

  useEffect(() => {
    if (!user) return;
    const userId = user.id;

    const findFriend = (friendId: number) => {
      const state = getStateRef.current();
      return state.friend?.friends.find(
        (f: Friend) => f.id === friendId && !f.deleted,
      );
    };

    const findGroup = (groupId: number) => {
      const state = getStateRef.current();
      return state.group?.groups.find(
        (g: Group) => g.id === groupId && !g.quit,
      );
    };

    const handlePrivateMessage = (raw: RawMessage) => {
      const selfSend = raw.sendId === userId;
      const friendId = selfSend ? raw.recvId ?? 0 : raw.sendId ?? 0;
      const chatInfo = { type: 'PRIVATE' as const, targetId: friendId };

      if (isRtcPrivateMessage(raw.type ?? 0)) {
        return;
      }

      if (raw.type === MESSAGE_TYPE.READED) {
        dispatch(resetUnreadCount(chatInfo));
        return;
      }
      if (raw.type === MESSAGE_TYPE.RECALL) {
        const mid = Number(raw.content);
        const summaryContent = i18n.t('chat.message.recallSummary');
        const changes = {
          status: MESSAGE_STATUS.RECALL,
          content: summaryContent,
          type: MESSAGE_TYPE.TIP_TEXT,
        };
        dispatch(
          updateMessage({
            chatInfo,
            changes: { id: mid, ...changes },
            summaryUpdate: {
              lastContent: summaryContent,
              lastSendTime: raw.sendTime ?? Date.now(),
            },
          }),
        );
        const cid = getChatId('PRIVATE', friendId);
        chatDb
          .updateMessage(
            userId,
            cid,
            chatDb.getMessageKey({ id: mid }),
            changes,
          )
          .catch(() => {});
        emitMessageUpdate(cid, mid, changes);
        return;
      }
      if (raw.type === MESSAGE_TYPE.FRIEND_REQ_APPLY) {
        try {
          dispatch(
            addRequest(JSON.parse(raw.content ?? '{}') as FriendRequest),
          );
        } catch {
          const { id } = JSON.parse(raw.content ?? '{}');
          if (id) dispatch(removeRequest(id));
        } catch {
          const parsed = raw.content ? (JSON.parse(raw.content) as { userId?: number; terminal?: number; online?: boolean }) : null;
          const userIdOnline =
            parsed?.userId ??
            friendId;
          if (userIdOnline) {
            dispatch(
              updateOnlineStatus({
                userId: userIdOnline,
                online: parsed?.online ?? false,
                terminal: parsed?.terminal,
              }),
            );
          }
        } catch (e) {
          if (__DEV__)
            // line no-console
            console.error('[InitData] 解析 FRIEND_ONLINE 消息失败', e, raw.content);
        }
        return;
      }
      if (!isChatRenderableMessage(raw.type ?? -1)) {
        return;
      }
      const friend = findFriend(friendId);
      const showName = friend
        ? friend.remarkNickName || friend.nickName
        : i18n.t('common.unknownUser');
      const headImage = friend?.headImage ?? null;
      const chatInfoFull = {
        type: 'PRIVATE' as const,
        targetId: friendId,
        showName,
        headImage,
        isDnd: friend?.isDnd ?? false,
        isTop: friend?.isTop ?? false,
      };
      dispatch(openChat(chatInfoFull));
      const msg = toMessage(raw, selfSend, getChatId('PRIVATE', friendId));
      if (__DEV__)
        console.log(
          '[InitData] handlePrivateMessage 插入私聊 msgId=',
          msg.id,
          'content=',
          (msg.content ?? '').slice(0, 30),
        );
      dispatch(
        insertMessage({
          message: msg,
          chatInfo: chatInfoFull,
          options: { currentUserId: userId },
        }),
      );
      dispatch(moveChatToTop(chatInfoFull));
      const cid = getChatId('PRIVATE', friendId);
      chatDb.insertMessages(userId, cid, [msg]).catch(() => {});
      emitMessage(cid, msg);
      // 收到「他人」发来的私聊消息时按设置播放提示音；免打扰会话静默
      if (!selfSend) {
        void playMessageTipSound({ isDnd: friend?.isDnd ?? false });
      }
      scheduleSave();
    };

    const handleGroupMessage = (raw: RawMessage) => {
      const selfSend = raw.sendId === userId;
      const groupId = raw.groupId ?? 0;
      const chatInfo = { type: 'GROUP' as const, targetId: groupId };
      const parseGroupIncomingMembers = (content?: string) => {
        if (!content) return [] as Array<{ id: number; nickName: string; headImage?: string | null }>;
        try {
          const parsed = JSON.parse(content) as unknown;
          const userInfos = Array.isArray(parsed)
            ? parsed
            : (parsed as { userInfos?: unknown[] })?.userInfos ?? [];
          return userInfos
            .map((item: any) => {
              const id = Number(item?.id ?? 0);
              if (!id) return null;
              const nickName = String(item?.nickName ?? item?.userName ?? `${i18n.t('call.user')}${id}`);
              const headImage = item?.headImage ? String(item.headImage) : null;
              return { id, nickName, headImage };
            })
            .filter((item): item is { id: number; nickName: string; headImage?: string | null } => item !== null);
        } catch {
          return [];
        }
      };

      if (isRtcGroupMessage(raw.type ?? 0)) {
        return;
      }

      if (raw.sendId && raw.sendNickName) {
        const f = findFriend(raw.sendId);
        if (f?.remarkNickName) raw.sendNickName = f.remarkNickName;
      }
      if (raw.type === MESSAGE_TYPE.READED) {
        dispatch(resetUnreadCount(chatInfo));
        dispatch(resetAtMessage(chatInfo));
        return;
      }
      if (raw.type === MESSAGE_TYPE.RECEIPT && raw.id != null) {
        const changes = {
          readedCount: raw.readedCount,
          receiptOk: raw.receiptOk,
        };
        dispatch(
          updateMessage({ chatInfo, changes: { id: raw.id, ...changes } }),
        );
        const cid = getChatId('GROUP', groupId);
        chatDb
          .updateMessage(
            userId,
            cid,
            chatDb.getMessageKey({ id: raw.id }),
            changes,
          )
          .catch(() => {});
        emitMessageUpdate(cid, raw.id, changes);
        return;
      }
      if (raw.type === MESSAGE_TYPE.RECALL) {
        const mid = Number(raw.content);
        const recallName = selfSend
          ? i18n.t('common.me')
          : raw.sendNickName || i18n.t('common.otherParty');
        const summaryContent = i18n.t('chat.message.recallSummaryOther', {
          name: recallName,
        });
        const changes = {
          status: MESSAGE_STATUS.RECALL,
          content: summaryContent,
          type: MESSAGE_TYPE.TIP_TEXT,
        };
        dispatch(
          updateMessage({
            chatInfo,
            changes: { id: mid, ...changes },
            summaryUpdate: {
              lastContent: summaryContent,
              lastSendTime: raw.sendTime ?? Date.now(),
            },
          }),
        );
        const cid = getChatId('GROUP', groupId);
        chatDb
          .updateMessage(
            userId,
            cid,
            chatDb.getMessageKey({ id: mid }),
            changes,
          )
          .catch(() => {});
        emitMessageUpdate(cid, mid, changes);
        return;
      }
      if (raw.type === MESSAGE_TYPE.GROUP_NEW) {
        try {
          dispatch(addGroup(JSON.parse(raw.content ?? '{}') as Group));
        } catch {
        const group = findGroup(groupId);
        const showName = group?.name ?? i18n.t('group.detail.unknownGroup');
        const headImage = group?.headImage ?? null;
        const chatInfoFull = {
          type: 'GROUP' as const,
          targetId: groupId,
          showName,
          headImage,
          isDnd: group?.isDnd ?? false,
          isTop: group?.isTop ?? false,
        };
        dispatch(openChat(chatInfoFull));
        const pinName = raw.sendNickName ?? i18n.t('common.user');
        let tipContent: string;
        try {
          const parsed = raw.content ? JSON.parse(raw.content) : null;
          if (
            parsed &&
            typeof parsed === 'object' &&
            (parsed.id != null || parsed.messageId != null)
          ) {
            tipContent = i18n.t('chat.message.pinSummary', { name: pinName });
          } else {
            tipContent = i18n.t('chat.message.unpinSummary', { name: pinName });
          }
        } catch {
          tipContent = i18n.t('chat.message.unpinSummary', { name: pinName });
        }
        const tipMsg: Message = {
          id: 0,
          chatId: getChatId('GROUP', groupId),
          tmpId: `tip_pin_${groupId}_${raw.sendTime ?? Date.now()}`,
          sendId: raw.sendId ?? 0,
          type: MESSAGE_TYPE.TIP_TEXT,
          content: tipContent,
          sendTime: raw.sendTime ?? Date.now(),
          status: MESSAGE_STATUS.PENDING,
          selfSend: false,
        };
        dispatch(
          insertMessage({
            message: tipMsg,
            chatInfo: chatInfoFull,
            options: { currentUserId: userId },
          }),
        );
        dispatch(moveChatToTop(chatInfoFull));
        const cid = getChatId('GROUP', groupId);
        chatDb.insertMessages(userId, cid, [tipMsg]).catch(() => {});
        emitMessage(cid, tipMsg);
        scheduleSave();
        const gPin = findGroup(groupId);
        if (gPin) {
          let nextTopId: number | null = null;
          try {
            const parsedPin = raw.content
              ? (JSON.parse(raw.content) as Record<string, unknown>)
              : null;
            if (parsedPin && typeof parsedPin === 'object') {
              const mid = Number(parsedPin.messageId ?? parsedPin.id);
              if (Number.isFinite(mid) && mid > 0) nextTopId = mid;
            }
          } catch {
            nextTopId = null;
          }
          dispatch(updateGroup({ ...gPin, topMessageId: nextTopId }));
        }
        return;
      }
      if (!isChatRenderableMessage(raw.type ?? -1)) {
        return;
      }
      const group = findGroup(groupId);
      const showName = group?.name ?? i18n.t('group.detail.unknownGroup');
      const headImage = group?.headImage ?? null;
      const chatInfoFull = {
        type: 'GROUP' as const,
        targetId: groupId,
        showName,
        headImage,
        isDnd: group?.isDnd ?? false,
        isTop: group?.isTop ?? false,
      };
      dispatch(openChat(chatInfoFull));
      const msg = toMessage(raw, selfSend, getChatId('GROUP', groupId));
      msg.senderName = raw.sendNickName ?? msg.senderName;
      if (__DEV__)
        console.log(
          '[InitData] handleGroupMessage 插入群聊 msgId=',
          msg.id,
          'groupId=',
          groupId,
          'content=',
          (msg.content ?? '').slice(0, 30),
        );
      dispatch(
        insertMessage({
          message: msg,
          chatInfo: chatInfoFull,
          options: { currentUserId: userId },
        }),
      );
      dispatch(moveChatToTop(chatInfoFull));
      const cid = getChatId('GROUP', groupId);
      chatDb.insertMessages(userId, cid, [msg]).catch(() => {});
      emitMessage(cid, msg);
      // 群消息：自己发的、免打扰群均不播放
      if (!selfSend) {
        void playMessageTipSound({ isDnd: group?.isDnd ?? false });
      }
      scheduleSave();
    };

    const handleSystemMessage = (raw: RawMessage) => {
      const chatInfoFull = {
        type: 'SYSTEM' as const,
        targetId: 0,
        showName: i18n.t('chat.system.title'),
        headImage: null,
        isDnd: false,
        isTop: false,
      };
      dispatch(openChat(chatInfoFull));
      const msg = toMessage(raw, false, getChatId('SYSTEM', 0));
      dispatch(insertMessage({ message: msg, chatInfo: chatInfoFull }));
      dispatch(moveChatToTop(chatInfoFull));
      const cid = getChatId('SYSTEM', 0);
      chatDb.insertMessages(userId, cid, [msg]).catch(() => {});
      emitMessage(cid, msg);
      // 系统消息默认也提示一次
      void playMessageTipSound();
      scheduleSave();
    };

    const scheduleSave = () => {
      if (saveTimerRef.current) clearTimeout(saveTimerRef.current);
      saveTimerRef.current = setTimeout(() => {
        saveTimerRef.current = null;
        const latest = getStateRef.current();
        chatDb
          .save(userId, {
            chats: latest.chat.chats,
            privateMsgMaxId: latest.chat.privateMsgMaxId,
            groupMsgMaxId: latest.chat.groupMsgMaxId,
            systemMsgSeqNo: latest.chat.systemMsgSeqNo,
          })
          .catch(() => {});
      }, 1500);
    };

    const collectOfflinePrivate = (
      raw: RawMessage,
    ): { chatId: string; entry: ChatEntry } | null => {
      if (!isChatRenderableMessage(raw.type ?? -1)) return null;
      const selfSend = raw.sendId === userId;
      const friendId = selfSend ? raw.recvId ?? 0 : raw.sendId ?? 0;
      if (
        isRtcPrivateMessage(raw.type ?? 0) ||
        raw.type === MESSAGE_TYPE.READED ||
        raw.type === MESSAGE_TYPE.RECALL ||
        raw.type === MESSAGE_TYPE.FRIEND_REQ_APPLY ||
        raw.type === MESSAGE_TYPE.FRIEND_REQ_APPROVE ||
        raw.type === MESSAGE_TYPE.FRIEND_REQ_REJECT ||
        raw.type === MESSAGE_TYPE.FRIEND_REQ_RECALL ||
        raw.type === MESSAGE_TYPE.FRIEND_NEW ||
        raw.type === MESSAGE_TYPE.FRIEND_DEL
      )
        return null;
      const friend = findFriend(friendId);
      const chatId = getChatId('PRIVATE', friendId);
      const msg = toMessage(raw, selfSend, chatId);
      const unread =
        !msg.selfSend &&
        msg.status !== MESSAGE_STATUS.READED &&
        msg.status !== MESSAGE_STATUS.RECALL &&
        msg.type !== MESSAGE_TYPE.TIP_TEXT
          ? 1
          : 0;
      const lastContent = lastContentFromMessage(msg, userId);
      return {
        chatId,
        entry: {
          chatInfoFull: {
            type: 'PRIVATE',
            targetId: friendId,
            showName: friend
              ? friend.remarkNickName || friend.nickName
              : i18n.t('common.unknownUser'),
            headImage: friend?.headImage ?? null,
            isDnd: friend?.isDnd ?? false,
            isTop: friend?.isTop ?? false,
          },
          messages: [msg],
          unreadCount: unread,
          lastContent,
          lastSendTime: msg.sendTime,
          atMe: false,
          atAll: false,
        },
      };
    };
    const collectOfflineGroup = (
      raw: RawMessage,
    ): { chatId: string; entry: ChatEntry } | null => {
      if (!isChatRenderableMessage(raw.type ?? -1)) return null;
      const selfSend = raw.sendId === userId;
      const groupId = raw.groupId ?? 0;
      if (
        isRtcGroupMessage(raw.type ?? 0) ||
        raw.type === MESSAGE_TYPE.READED ||
        raw.type === MESSAGE_TYPE.RECEIPT ||
        raw.type === MESSAGE_TYPE.RECALL ||
        raw.type === MESSAGE_TYPE.GROUP_NEW ||
        raw.type === MESSAGE_TYPE.GROUP_DEL ||
        raw.type === MESSAGE_TYPE.GROUP_TOP_MESSAGE ||
        raw.type === MESSAGE_TYPE.GROUP_DND ||
        raw.type === MESSAGE_TYPE.GROUP_TOP ||
        raw.type === MESSAGE_TYPE.GROUP_ALL_MUTED ||
        raw.type === MESSAGE_TYPE.GROUP_MEMBER_MUTED
      )
        return null;
      if (raw.sendId && raw.sendNickName) {
        const f = findFriend(raw.sendId);
        if (f?.remarkNickName) raw.sendNickName = f.remarkNickName;
      }
      const group = findGroup(groupId);
      const chatId = getChatId('GROUP', groupId);
      const msg = toMessage(raw, selfSend, chatId);
      msg.senderName = raw.sendNickName ?? msg.senderName;
      const unread =
        !msg.selfSend &&
        msg.status !== MESSAGE_STATUS.READED &&
        msg.type !== MESSAGE_TYPE.TIP_TEXT
          ? 1
          : 0;
      const lastContent = lastContentFromMessage(msg, userId);
      const atIds =
        typeof msg.atUserIds === 'string'
          ? msg.atUserIds.split(',').map(Number)
          : msg.atUserIds;
      const atMe = !!(atIds && atIds.includes(userId));
      const atAll = !!(atIds && atIds.includes(-1));
      return {
        chatId,
        entry: {
          chatInfoFull: {
            type: 'GROUP',
            targetId: groupId,
            showName: group?.name ?? i18n.t('group.detail.unknownGroup'),
            headImage: group?.headImage ?? null,
            isDnd: group?.isDnd ?? false,
            isTop: group?.isTop ?? false,
          },
          messages: [msg],
          unreadCount: unread,
          lastContent,
          lastSendTime: msg.sendTime,
          sendNickName: msg.senderName,
          atMe,
          atAll,
        },
      };
    };
    const collectOfflineSystem = (
      raw: RawMessage,
    ): { chatId: string; entry: ChatEntry } | null => {
      if (
        raw.type === MESSAGE_TYPE.READED ||
        raw.type === MESSAGE_TYPE.USER_BANNED ||
        raw.type === MESSAGE_TYPE.USER_UNREG
      )
        return null;
      const chatId = getChatId('SYSTEM', 0);
      const msg = toMessage(raw, false, chatId);
      const chatInfoFull = {
        type: 'SYSTEM' as const,
        targetId: 0,
        showName: i18n.t('chat.system.title'),
        headImage: null,
        isDnd: false,
        isTop: false,
      };
      return {
        chatId,
        entry: {
          chatInfoFull,
          messages: [msg],
          unreadCount: 1,
          lastContent: msg.title ?? msg.content,
          lastSendTime: msg.sendTime,
          atMe: false,
          atAll: false,
        },
      };
    };

    const mergeOfflineIntoChats = (
      baseChats: Chat[],
      byChatId: Map<string, ChatEntry>,
      maxPrivateId: number,
      maxGroupId: number,
      maxSystemSeqNo: number,
    ): {
      chats: Chat[];
      privateMsgMaxId: number;
      groupMsgMaxId: number;
      systemMsgSeqNo: number;
    } => {
      const chatMap = new Map<string, Chat>();
      baseChats.forEach(c => chatMap.set(c.id, { ...c }));
      let privateMsgMaxId = maxPrivateId;
      let groupMsgMaxId = maxGroupId;
      let systemMsgSeqNo = maxSystemSeqNo;
      byChatId.forEach((entry, cid) => {
        const existing = chatMap.get(cid);
        const lastMsg = entry.messages[entry.messages.length - 1];
        if (lastMsg?.id && cid.startsWith('PRIVATE_'))
          privateMsgMaxId = Math.max(privateMsgMaxId, lastMsg.id);
        if (lastMsg?.id && cid.startsWith('GROUP_'))
          groupMsgMaxId = Math.max(groupMsgMaxId, lastMsg.id);
        if (lastMsg?.seqNo != null && cid.startsWith('SYSTEM_'))
          systemMsgSeqNo = Math.max(systemMsgSeqNo, lastMsg.seqNo);
        const chat: Chat = existing
          ? {
              ...existing,
              lastContent: entry.lastContent,
              lastSendTime: entry.lastSendTime,
              unreadCount: existing.unreadCount + entry.unreadCount,
              sendNickName: entry.sendNickName ?? existing.sendNickName,
              atMe: existing.atMe || entry.atMe,
              atAll: existing.atAll || entry.atAll,
            }
          : {
              id: cid,
              type: entry.chatInfoFull.type,
              targetId: entry.chatInfoFull.targetId,
              showName: entry.chatInfoFull.showName,
              headImage: entry.chatInfoFull.headImage ?? null,
              lastContent: entry.lastContent,
              lastSendTime: entry.lastSendTime,
              unreadCount: entry.unreadCount,
              isDnd: entry.chatInfoFull.isDnd,
              isTop: entry.chatInfoFull.isTop,
              atMe: entry.atMe,
              atAll: entry.atAll,
              sendNickName: entry.sendNickName ?? null,
              messages: [],
            };
        chatMap.set(cid, chat);
      });
      const chats = Array.from(chatMap.values());
      chats.sort((a, b) => b.lastSendTime - a.lastSendTime);
      return { chats, privateMsgMaxId, groupMsgMaxId, systemMsgSeqNo };
    };

    const flushBuffers = () => {
      privateBuffer.current.forEach(m => handlePrivateMessage(m));
      groupBuffer.current.forEach(m => handleGroupMessage(m));
      systemBuffer.current.forEach(m => handleSystemMessage(m));
      privateBuffer.current = [];
      groupBuffer.current = [];
      systemBuffer.current = [];
    };

    const onConnected = () => {
      if (__DEV__) {
        // line no-console
        console.log('[InitData] WS 已连接，开始拉取离线消息…');
      }
      // WS 上线后刷新好友/群列表，确保从服务端取到当前在线状态与最新群成员
      // 缓解后端 `friend/list` 不主动下发 online 字段时的「好友列表在线状态不准」
      dispatch(loadFriends());
      dispatch(loadGroups());
      dispatch(setLoading(true));
      const state = getStateRef.current();
      const pmId = state.chat?.privateMsgMaxId ?? 0;
      const gmId = state.chat?.groupMsgMaxId ?? 0;
      const sSeq = state.chat?.systemMsgSeqNo ?? 0;
      Promise.all([
        messageApi
          .loadPrivateOfflineMessage(pmId)
          .then(r =>
            r.code === 200 && r.data ? (r.data as RawMessage[]) : [],
          ),
        messageApi
          .loadGroupOfflineMessage(gmId)
          .then(r =>
            r.code === 200 && r.data ? (r.data as RawMessage[]) : [],
          ),
        messageApi
          .loadSystemOfflineMessage(sSeq)
          .then(r =>
            r.code === 200 && r.data ? (r.data as RawMessage[]) : [],
          ),
      ]).then(async ([privateList, groupList, systemList]) => {
        if (__DEV__) {
          // line no-console
          console.log('[InitData] 离线消息拉取完成', {
            private: privateList.length,
            group: groupList.length,
            system: systemList.length,
          });
        }
        const byChatId = new Map<string, ChatEntry>();
        const append = (cid: string, e: ChatEntry) => {
          const cur = byChatId.get(cid);
          if (!cur) {
            byChatId.set(cid, { ...e, messages: [...e.messages] });
            return;
          }
          cur.messages.push(...e.messages);
          cur.unreadCount += e.unreadCount;
          cur.lastContent = e.lastContent;
          cur.lastSendTime = e.lastSendTime;
          cur.sendNickName = e.sendNickName ?? cur.sendNickName;
          cur.atMe = cur.atMe || e.atMe;
          cur.atAll = cur.atAll || e.atAll;
        };
        privateList.forEach(m => {
          const r = collectOfflinePrivate(m);
          if (r) append(r.chatId, r.entry);
        });
        groupList.forEach(m => {
          const r = collectOfflineGroup(m);
          if (r) append(r.chatId, r.entry);
        });
        systemList.forEach(m => {
          const r = collectOfflineSystem(m);
          if (r) append(r.chatId, r.entry);
        });
        for (const [chatId, entry] of byChatId) {
          await chatDb.insertMessages(userId, chatId, entry.messages);
        }
        const baseChats = getStateRef.current().chat.chats;
        const { chats, privateMsgMaxId, groupMsgMaxId, systemMsgSeqNo } =
          mergeOfflineIntoChats(baseChats, byChatId, pmId, gmId, sSeq);
        dispatch(setChats(chats));
        dispatch(setPrivateMsgMaxId(privateMsgMaxId));
        dispatch(setGroupMsgMaxId(groupMsgMaxId));
        dispatch(setSystemMsgSeqNo(systemMsgSeqNo));
        dispatch(setLoading(false));
        await chatDb.save(userId, {
          chats,
          privateMsgMaxId,
          groupMsgMaxId,
          systemMsgSeqNo,
        });
        flushBuffers();
      });
    };

    const onMessage = (cmd: number, data: unknown) => {
      const raw = (data ?? {}) as RawMessage;
      if (__DEV__ && cmd >= 3) {
        // line no-console
        console.log(
          '[InitData] onMessage cmd=',
          cmd,
          'loading=',
          loadingRef.current,
          'groupId=',
          raw.groupId,
          'sendId=',
          raw.sendId,
        );
      }
      if (cmd === 2) {
        if (wsReauthRef.current) return;
        wsReauthRef.current = true;
        (async () => {
          const refreshed = await refreshAccessToken();
          const latestToken = getAccessToken();
          if (refreshed && latestToken) {
            ws.disconnect();
            ws.connect(config.WS_URL, latestToken);
          } else {
            dispatch(logout());
          }
          wsReauthRef.current = false;
        })().catch(() => {
          wsReauthRef.current = false;
          dispatch(logout());
        });
        return;
      }
      if (cmd === 3) {
        if (loadingRef.current) {
          privateBuffer.current.push(raw);
          if (__DEV__)
            console.log(
              '[InitData] 私聊消息缓冲，当前buffer长度=',
              privateBuffer.current.length,
            );
        } else {
          handlePrivateMessage(raw);
        }
        return;
      }
      if (cmd === 4) {
        if (loadingRef.current) {
          groupBuffer.current.push(raw);
          if (__DEV__)
            console.log(
              '[InitData] 群聊消息缓冲，当前buffer长度=',
              groupBuffer.current.length,
            );
        } else {
          handleGroupMessage(raw);
        }
        return;
      }
      if (cmd === 5) {
        if (loadingRef.current) {
          systemBuffer.current.push(raw);
          if (__DEV__) console.log('[InitData] 系统消息缓冲');
        } else {
          handleSystemMessage(raw);
        }
      }
    };

    if (__DEV__) {
      // line no-console
      console.log('[InitData] 注册 WS 监听器 userId=', userId);
    }
    const unsubConn = ws.onConnected(onConnected);
    const unsubMsg = ws.onMessage(onMessage);
    return () => {
      unsubConn();
      unsubMsg();
      if (saveTimerRef.current) {
        clearTimeout(saveTimerRef.current);
        saveTimerRef.current = null;
      }
    };
  }, [dispatch, foregroundKey, user]);

  return (
    <>
      {children}
      {loading ? (
        <Modal visible transparent statusBarTranslucent>
          <View style={loadingStyles.mask}>
            <View style={loadingStyles.box}>
              <ActivityIndicator size="large" color={colors.primary} />
              <Text style={loadingStyles.text}>{t('sync.messages')}</Text>
            </View>
          </View>
        </Modal>
      ) : null}
    </>
  );
}

const loadingStyles = StyleSheet.create({
  mask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.3)',
    justifyContent: 'center',
    alignItems: 'center',
  },
  box: {
    backgroundColor: colors.card,
    borderRadius: 12,
    paddingVertical: 24,
    paddingHorizontal: 32,
    alignItems: 'center',
    minWidth: 160,
  },
  text: { marginTop: 12, fontSize: 15, color: colors.text },
});
