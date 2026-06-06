interface ChatState {
  chats: Chat[];
  totalUnreadCount: number;
  loading: boolean;
  privateMsgMaxId: number;
  groupMsgMaxId: number;
  systemMsgSeqNo: number;
}

const initialState: ChatState = {
  chats: [],
  totalUnreadCount: 0,
  loading: false,
  privateMsgMaxId: 0,
  groupMsgMaxId: 0,
  systemMsgSeqNo: 0,
};

export function getChatId(type: ChatType, targetId: number): string {
  return `${type}_${targetId}`;
}

export function lastContentFromMessage(
  msg: Message,
  currentUserId?: number | null,
): string {
  const decoded = decodeMessageContent(msg);
  switch (msg.type) {
    case MESSAGE_TYPE.IMAGE:
      return i18n.t('chat.message.image');
    case MESSAGE_TYPE.VIDEO:
      return i18n.t('chat.message.video');
    case MESSAGE_TYPE.FILE:
      return i18n.t('chat.message.file');
    case MESSAGE_TYPE.AUDIO:
      return i18n.t('chat.message.audio');
    case MESSAGE_TYPE.USER_CARD:
      return i18n.t('chat.message.userCard') + ' ' + (decoded.decodedContent.userCard?.nickName || '');
    case MESSAGE_TYPE.GROUP_CARD:
      return i18n.t('chat.message.groupCard') + ' ' + (decoded.decodedContent.groupCard?.groupName || '');
    case MESSAGE_TYPE.STICKER:
      return i18n.t('chat.message.sticker') + ' ' + (decoded.decodedContent.sticker?.name || '');
    case MESSAGE_TYPE.LOCATION:
      return (
        i18n.t('chat.message.location') +
        ' ' +
        (decoded.decodedContent.location?.address || '')
      ).trim();
    case MESSAGE_TYPE.MERGE_FORWARD: {
      const msgs = decoded.decodedContent.mergeForward?.messages;
      const count = Array.isArray(msgs) ? msgs.length : 0;
function recalcTotalUnread(chats: Chat[]): number {
  return chats.reduce((sum, c) => sum + c.unreadCount, 0);
}

// --- Async thunks ---

export const loadFromStorage = createAsyncThunk(
  'chat/loadFromStorage',
  async (userId: number) => {
    return chatDb.load(userId);
  },
);

export const saveToStorage = createAsyncThunk(
  'chat/saveToStorage',
  async ({ userId, state }: { userId: number; state: ChatState }) => {
    await chatDb.save(userId, {
      chats: state.chats,
      privateMsgMaxId: state.privateMsgMaxId,
      groupMsgMaxId: state.groupMsgMaxId,
      systemMsgSeqNo: state.systemMsgSeqNo,
    });
  },
);

// --- Slice ---

const chatSlice = createSlice({
  name: 'chat',
  initialState,
  reducers: {
    setChats(state, action: PayloadAction<Chat[]>) {
      state.chats = action.payload;
      state.totalUnreadCount = recalcTotalUnread(state.chats);
    },

    setLoading(state, action: PayloadAction<boolean>) {
      state.loading = action.payload;
    },

    setTotalUnreadCount(state, action: PayloadAction<number>) {
      state.totalUnreadCount = action.payload;
    },

    setPrivateMsgMaxId(state, action: PayloadAction<number>) {
      state.privateMsgMaxId = action.payload;
    },

    setGroupMsgMaxId(state, action: PayloadAction<number>) {
      state.groupMsgMaxId = action.payload;
    },

    setSystemMsgSeqNo(state, action: PayloadAction<number>) {
      state.systemMsgSeqNo = action.payload;
    },

    updateChat(
      state,
      action: PayloadAction<{ chatId: string; changes: Partial<Chat> }>,
    ) {
      const { chatId, changes } = action.payload;
      const chat = state.chats.find((c) => c.id === chatId);
      if (!chat) return;
      const wasTop = chat.isTop;
      Object.assign(chat, changes);
      if (changes.isTop !== undefined && changes.isTop !== wasTop) {
        state.chats.sort((a, b) => {
          if (a.isTop !== b.isTop) return a.isTop ? -1 : 1;
          return (b.lastSendTime ?? 0) - (a.lastSendTime ?? 0);
        });
      }
    },

    openChat(
      state,
      action: PayloadAction<
        Omit<Chat, 'id' | 'lastContent' | 'lastSendTime' | 'unreadCount' | 'atMe' | 'atAll'>
      >,
    ) {
      const chatInfo = action.payload;
      const id = getChatId(chatInfo.type, chatInfo.targetId);
      const existing = state.chats.find((c) => c.id === id);
      if (existing) {
        const idx = state.chats.indexOf(existing);
        if (idx > 0) {
          const topCount = state.chats.filter((c) => c.isTop).length;
          const insertIdx = idx < topCount ? 0 : topCount;
          if (idx !== insertIdx) {
            state.chats.splice(idx, 1);
            state.chats.splice(insertIdx, 0, existing);
          }
        }
        return;
      }
      const chat: Chat = {
        id,
        type: chatInfo.type,
        targetId: chatInfo.targetId,
        showName: chatInfo.showName,
        headImage: chatInfo.headImage ?? null,
        lastContent: null,
        lastSendTime: Date.now(),
        unreadCount: 0,
        isDnd: chatInfo.isDnd ?? false,
        isTop: chatInfo.isTop ?? false,
        atMe: false,
        atAll: false,
        sendNickName: chatInfo.sendNickName,
        companyName: chatInfo.companyName,
        messages: [],
      };
      state.chats.unshift(chat);
    },

      const { message: msgInfo, chatInfo, options } = action.payload;
      const currentUserId = options?.currentUserId;

      if (msgInfo.id && chatInfo.type === 'PRIVATE' && msgInfo.id > state.privateMsgMaxId) {
        state.privateMsgMaxId = msgInfo.id;
      }
      if (msgInfo.id && chatInfo.type === 'GROUP' && msgInfo.id > state.groupMsgMaxId) {
        state.groupMsgMaxId = msgInfo.id;
      }
      if (msgInfo.seqNo != null && chatInfo.type === 'SYSTEM' && msgInfo.seqNo > state.systemMsgSeqNo) {
        state.systemMsgSeqNo = msgInfo.seqNo;
      }

      const chat = state.chats.find(
        (c) => c.type === chatInfo.type && c.targetId === chatInfo.targetId,
      );
      if (!chat) {
        if (__DEV__) {
          // line no-console
          console.log('[chatSlice] insertMessage 未找到会话 chatInfo=', chatInfo, 'chats数量=', state.chats.length);
        }
        return;
      }

      chat.lastContent = lastContentFromMessage(msgInfo, currentUserId);
      chat.lastSendTime = msgInfo.sendTime;
      chat.sendNickName = msgInfo.senderName ?? chat.sendNickName;

      if (
        !msgInfo.selfSend &&
        msgInfo.status !== MESSAGE_STATUS.READED &&
        msgInfo.status !== MESSAGE_STATUS.RECALL &&
        msgInfo.type !== MESSAGE_TYPE.TIP_TEXT
      ) {
        chat.unreadCount++;
      }

      if (
        !msgInfo.selfSend &&
        chatInfo.type === 'GROUP' &&
        msgInfo.atUserIds &&
        msgInfo.status !== MESSAGE_STATUS.READED
      ) {
        const atIds =
          typeof msgInfo.atUserIds === 'string'
            ? msgInfo.atUserIds.split(',').map(Number)
            : msgInfo.atUserIds;
        if ((atIds as number[]).includes(-1)) chat.atAll = true;
        if (currentUserId != null && (atIds as number[]).includes(currentUserId))
          chat.atMe = true;
      }

      state.totalUnreadCount = recalcTotalUnread(state.chats);
    },

      const { chatInfo, summaryUpdate } = action.payload;
      const chat = state.chats.find(
        (c) => c.type === chatInfo.type && c.targetId === chatInfo.targetId,
      );
      if (!chat) return;
      if (summaryUpdate) {
        if (summaryUpdate.lastContent != null) chat.lastContent = summaryUpdate.lastContent;
        if (summaryUpdate.lastSendTime != null) chat.lastSendTime = summaryUpdate.lastSendTime;
      }
    },

      const chatId = getChatId(action.payload.type, action.payload.targetId);
      const chat = state.chats.find((c) => c.id === chatId);
      if (chat) chat.unreadCount = 0;
      state.totalUnreadCount = recalcTotalUnread(state.chats);
    },

    resetAtMessage(
      state,
      action: PayloadAction<{ type: ChatType; targetId: number }>,
    ) {
      const chatId = getChatId(action.payload.type, action.payload.targetId);
      const chat = state.chats.find((c) => c.id === chatId);
      if (chat) {
        chat.atMe = false;
        chat.atAll = false;
      }
    },

    moveChatToTop(
      state,
      action: PayloadAction<{ type: ChatType; targetId: number }>,
    ) {
      if (state.loading) return;
      const idx = state.chats.findIndex(
        (c) => c.type === action.payload.type && c.targetId === action.payload.targetId,
      );
      if (idx <= 0) return;
      const topCount = state.chats.filter((c) => c.isTop).length;
      const insertIdx = idx < topCount ? 0 : topCount;
      if (idx === insertIdx) return;
      const [item] = state.chats.splice(idx, 1);
      state.chats.splice(insertIdx, 0, item);
    },

      const {
        friendId,
        nickName,
        remarkNickName,
        headImage,
        headImageThumb,
        isDnd,
        isTop,
      } = action.payload;
      const chat = state.chats.find((c) => c.type === 'PRIVATE' && c.targetId === friendId);
      if (!chat) return;
      const showName =
        (remarkNickName && remarkNickName.trim())
        || (nickName && nickName.trim())
        || chat.showName;
      chat.showName = showName;
      const avatar = headImageThumb ?? headImage;
      if (avatar != null) {
        chat.headImage = avatar;
      }
      if (typeof isDnd === 'boolean') chat.isDnd = isDnd;
      if (typeof isTop === 'boolean') chat.isTop = isTop;
    },

      const {
        groupId,
        name,
        remarkGroupName,
        headImage,
        headImageThumb,
        isDnd,
        isTop,
      } = action.payload;
      const chat = state.chats.find((c) => c.type === 'GROUP' && c.targetId === groupId);
      if (!chat) return;
      const showName =
        (remarkGroupName && remarkGroupName.trim())
        || (name && name.trim())
        || chat.showName;
      chat.showName = showName;
      const avatar = headImageThumb ?? headImage;
      if (avatar != null) {
        chat.headImage = avatar;
      }
      if (typeof isDnd === 'boolean') chat.isDnd = isDnd;
      if (typeof isTop === 'boolean') chat.isTop = isTop;
    },

    clearChat(state) {
      Object.assign(state, initialState);
    },
  },
  extraReducers: (builder) => {
    builder.addCase(loadFromStorage.fulfilled, (state, action) => {
      const payload = action.payload;
      if (
        payload.chats.length > 0 ||
        payload.privateMsgMaxId > 0 ||
        payload.groupMsgMaxId > 0 ||
        payload.systemMsgSeqNo > 0
      ) {
        const seen = new Set<string>();
        const chats = payload.chats.filter((c) => {
          if (seen.has(c.id)) return false;
          seen.add(c.id);
          return true;
        });
        state.chats = chats;
        state.privateMsgMaxId = payload.privateMsgMaxId;
        state.groupMsgMaxId = payload.groupMsgMaxId;
        state.systemMsgSeqNo = payload.systemMsgSeqNo;
        state.totalUnreadCount = recalcTotalUnread(chats);
      }
    });
  },
});

export const {
  setChats,
  setLoading,
  setTotalUnreadCount,
  setPrivateMsgMaxId,
  setGroupMsgMaxId,
  setSystemMsgSeqNo,
  updateChat,
  openChat,
  insertMessage,
  updateMessage,
  removeMessage,
  removeChat,
  clearChatMessages,
  resetUnreadCount,
  resetAtMessage,
  moveChatToTop,
  clearChat,
  syncChatFromFriend,
  syncChatFromGroup,
} = chatSlice.actions;

export const reconcileChatsWithContacts = createAsyncThunk(
  'chat/reconcileChatsWithContacts',
  async (_, { dispatch, getState }) => {
    const s = getState() as {
      friend: { friends: Friend[] };
      group: { groups: Group[] };
    };
    for (const f of s.friend.friends) {
      if (f.deleted) continue;
      dispatch(
        syncChatFromFriend({
          friendId: f.id,
          nickName: f.nickName,
          remarkNickName: f.remarkNickName,
          headImage: f.headImage,
          headImageThumb: f.headImageThumb,
          isDnd: f.isDnd,
          isTop: f.isTop,
        }),
      );
    }
    for (const g of s.group.groups) {
      if (g.quit) continue;
      dispatch(
        syncChatFromGroup({
          groupId: g.id,
          name: g.name,
          remarkGroupName: g.remarkGroupName,
          headImage: g.headImage,
          headImageThumb: g.headImageThumb,
          isDnd: g.isDnd,
          isTop: g.isTop,
        }),
      );
    }
    const chatState = (getState() as { chat: ChatState }).chat;
    const sorted = [...chatState.chats].sort((a, b) => {
      if (a.isTop !== b.isTop) return a.isTop ? -1 : 1;
      return (b.lastSendTime ?? 0) - (a.lastSendTime ?? 0);
    });
    dispatch(setChats(sorted));
  },
);

// --- Selectors ---

export const selectChats = (state: { chat: ChatState }) => state.chat.chats;
export const selectTotalUnreadCount = (state: { chat: ChatState }) => state.chat.totalUnreadCount;
export const selectLoading = (state: { chat: ChatState }) => state.chat.loading;
export const selectPrivateMsgMaxId = (state: { chat: ChatState }) => state.chat.privateMsgMaxId;
export const selectGroupMsgMaxId = (state: { chat: ChatState }) => state.chat.groupMsgMaxId;
export const selectSystemMsgSeqNo = (state: { chat: ChatState }) => state.chat.systemMsgSeqNo;

export const selectChatByInfo = (type: ChatType, targetId: number) => (state: { chat: ChatState }) =>
  state.chat.chats.find((c) => c.type === type && c.targetId === targetId);

export const selectChatById = (chatId: string) => (state: { chat: ChatState }) =>
  state.chat.chats.find((c) => c.id === chatId);

  const messages = Array.isArray(messagesOrChat) ? messagesOrChat : messagesOrChat?.messages ?? [];
  if (messages.length === 0) return undefined;
  const isSystem = chatType === 'SYSTEM' || (!Array.isArray(messagesOrChat) && messagesOrChat?.type === 'SYSTEM');
  if (isSystem && msgInfo.seqNo != null) {
    return messages.find((m) => m.seqNo === msgInfo.seqNo);
  }
  if (msgInfo.id != null) {
    for (let i = messages.length - 1; i >= 0; i--) {
      const m = messages[i];
      if (m.id === msgInfo.id) return m;
      if (m.id != null && m.id < msgInfo.id) break;
    }
  }
  if (msgInfo.tmpId) {
    for (let i = messages.length - 1; i >= 0; i--) {
      if (messages[i].tmpId === msgInfo.tmpId) return messages[i];
    }
  }
  return undefined;
}

export default chatSlice.reducer;
