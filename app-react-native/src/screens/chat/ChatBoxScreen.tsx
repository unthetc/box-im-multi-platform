const audioPlayer = new AudioRecorderPlayer();
const AT_ALL_ID = -1;

interface SelectorMember {
  userId: number;
  nickName: string;
  headImage?: string | null;
interface GroupTopMessagePayload {
  id?: number | string | null;
  messageId?: number | string | null;
  sendId?: number | string | null;
  recvId?: number | string | null;
  groupId?: number | string | null;
  type?: number | string | null;
  content?: string | null;
  sendTime?: number | string | null;
  status?: number | string | null;
  receipt?: boolean | null;
  readedCount?: number | string | null;
  sendNickName?: string | null;
  sendHeadImage?: string | null;
}

  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const [isLoading, setIsLoading] = useState(true);
  const [hasError, setHasError] = useState(false);

  useEffect(() => {
    if (!visible || !uri) {
      setIsLoading(true);
      setHasError(false);
    }
  }, [visible, uri]);

  if (!visible || !uri) return null;

  return (
    <Modal transparent animationType="fade" statusBarTranslucent>
      <View style={styles.videoPreviewOverlay}>
        <View style={[styles.videoTopBar, { paddingTop: Math.max(8, insets.top) }]}>
          <TouchableOpacity
            style={styles.videoTopBarBtn}
            onPress={onClose}
            activeOpacity={0.8}
          >
            <IconFontFallback name="back" size={22} color={colors.card} />
          </TouchableOpacity>
          <Text style={styles.videoTopBarTitle} numberOfLines={1}>
            {t('chat.message.video')}
          </Text>
          <View style={styles.videoTopBarBtn} />
        </View>
        <View style={styles.videoPlayerCard}>
          <Video
            source={{ uri }}
            style={styles.videoPlayer}
            controls
            resizeMode="cover"
            onLoadStart={() => {
              setHasError(false);
              setIsLoading(true);
            }}
            onLoad={() => setIsLoading(false)}
            onError={() => {
              setHasError(true);
              setIsLoading(false);
            }}
          />
          {isLoading ? (
            <View style={styles.videoLoadingMask} pointerEvents="none">
              <ActivityIndicator size="large" color={colors.card} />
            </View>
          ) : null}
          {hasError ? (
            <View style={styles.videoErrorMask}>
              <Text style={styles.videoErrorText}>
                {t('chat.box.videoLoadFailed')}
              </Text>
              <TouchableOpacity
                style={styles.videoRetryBtn}
                onPress={() => {
                  setHasError(false);
                  setIsLoading(true);
                }}
              >
                <Text style={styles.videoRetryText}>{t('common.retry')}</Text>
              </TouchableOpacity>
            </View>
          ) : null}
        </View>
      </View>
    </Modal>
  );
}

function toSafeNumber(value: unknown): number | null {
  if (typeof value === 'number' && Number.isFinite(value)) return value;
  if (typeof value === 'string') {
    const parsed = Number(value);
    if (Number.isFinite(parsed)) return parsed;
  }
  return null;
}

function generateTmpId(): string {
  return `tmp_${Date.now()}_${Math.random().toString(36).slice(2, 9)}`;
}

function safeTextContent(raw: string | null | undefined): string {
  const s = raw ?? '';
  if (!s) return '';
  const trimmed = s.trim();
  if (!trimmed.startsWith('{')) return s;
  if (!/"key"\s*:/.test(trimmed)) return s;
  return formatKeyedSystemMessage(s, null) || s;
}

  const defaultName = t('common.user');
  const name = quote.senderName ?? defaultName;
  let content = t('chat.message.unsupported');
  const decoded = decodeMessageContent(quote);
  switch (quote.type) {
    case MESSAGE_TYPE.TEXT:
      content = safeTextContent(quote.content);
      break;
    case MESSAGE_TYPE.ACT_RT_VOICE:
      content = t('chat.message.voiceCall');
      break;
    case MESSAGE_TYPE.ACT_RT_VIDEO:
      content = t('chat.message.videoCall');
      break;
    case MESSAGE_TYPE.TIP_TEXT:
      content = safeTextContent(quote.content);
      break;
    case MESSAGE_TYPE.IMAGE:
      content = t('chat.message.image');
      break;
    case MESSAGE_TYPE.VIDEO:
      content = t('chat.message.video');
      break;
    case MESSAGE_TYPE.FILE:
      content = `${t('chat.message.file')} ${decoded.decodedContent.file?.name ?? ''}`.trim();
      break;
    case MESSAGE_TYPE.AUDIO:
      content = `${t('chat.message.audio')} ${decoded.decodedContent.audio?.duration ?? 0}"`.trim();
      break;
    case MESSAGE_TYPE.USER_CARD:
      content = `${t('chat.message.userCard')} ${decoded.decodedContent.userCard?.nickName ?? ''}`.trim();
      break;
    case MESSAGE_TYPE.GROUP_CARD:
      content = `${t('chat.message.groupCard')} ${decoded.decodedContent.groupCard?.groupName ?? ''}`.trim();
      break;
    case MESSAGE_TYPE.STICKER:
      content = `${t('chat.message.sticker')} ${decoded.decodedContent.sticker?.name ?? ''}`.trim();
      break;
    case MESSAGE_TYPE.LOCATION:
      content = `${t('chat.message.location')} ${decoded.decodedContent.location?.address ?? ''}`.trim();
      break;
    case MESSAGE_TYPE.MERGE_FORWARD:
      content =
        formatMergeForwardTitle(
          decoded.decodedContent.mergeForward?.title ?? '',
          null,
        ) || t('chat.message.mergeForward');
      break;
  }
  const prefix = name && name !== defaultName ? `${name}: ` : '';
  return `${prefix}${content}`;
}

  const decoded = decodeMessageContent(quote);
  switch (quote.type) {
    case MESSAGE_TYPE.TEXT:
      return safeTextContent(quote.content);
    case MESSAGE_TYPE.ACT_RT_VOICE:
      return t('chat.message.voiceCall');
    case MESSAGE_TYPE.ACT_RT_VIDEO:
      return t('chat.message.videoCall');
    case MESSAGE_TYPE.TIP_TEXT:
      return safeTextContent(quote.content);
    case MESSAGE_TYPE.IMAGE:
      return t('chat.message.image');
    case MESSAGE_TYPE.VIDEO:
      return t('chat.message.video');
    case MESSAGE_TYPE.FILE:
      return `${t('chat.message.file')} ${decoded.decodedContent.file?.name ?? ''}`.trim();
    case MESSAGE_TYPE.AUDIO:
      return `${t('chat.message.audio')} ${decoded.decodedContent.audio?.duration ?? 0}"`.trim();
    case MESSAGE_TYPE.USER_CARD:
      return `${t('chat.message.userCard')} ${decoded.decodedContent.userCard?.nickName ?? ''}`.trim();
    case MESSAGE_TYPE.GROUP_CARD:
      return `${t('chat.message.groupCard')} ${decoded.decodedContent.groupCard?.groupName ?? ''}`.trim();
    case MESSAGE_TYPE.STICKER:
      return `${t('chat.message.sticker')} ${decoded.decodedContent.sticker?.name ?? ''}`.trim();
    case MESSAGE_TYPE.LOCATION:
      return `${t('chat.message.location')} ${decoded.decodedContent.location?.address ?? ''}`.trim();
    case MESSAGE_TYPE.MERGE_FORWARD:
      return (
        formatMergeForwardTitle(
          decoded.decodedContent.mergeForward?.title ?? '',
          null,
        ) || t('chat.message.mergeForward')
      );
    default:
      return t('chat.message.unsupported');
  }
}

  const decoded = decodeMessageContent(msg);
  switch (msg.type) {
    case MESSAGE_TYPE.TEXT:
      return safeTextContent(msg.content);
    case MESSAGE_TYPE.TIP_TEXT:
      return safeTextContent(msg.content);
    case MESSAGE_TYPE.ACT_RT_VOICE:
      return t('chat.message.voiceCall');
    case MESSAGE_TYPE.ACT_RT_VIDEO:
      return t('chat.message.videoCall');
    case MESSAGE_TYPE.IMAGE:
      return t('chat.message.image');
    case MESSAGE_TYPE.VIDEO:
      return t('chat.message.video');
    case MESSAGE_TYPE.FILE:
      return `${t('chat.message.file')} ${decoded.decodedContent.file?.name ?? ''}`.trim();
    case MESSAGE_TYPE.AUDIO:
      return `${t('chat.message.audio')} ${decoded.decodedContent.audio?.duration ?? 0}"`.trim();
    case MESSAGE_TYPE.USER_CARD:
      return `${t('chat.message.userCard')} ${decoded.decodedContent.userCard?.nickName ?? ''}`.trim();
    case MESSAGE_TYPE.GROUP_CARD:
      return `${t('chat.message.groupCard')} ${decoded.decodedContent.groupCard?.groupName ?? ''}`.trim();
    case MESSAGE_TYPE.STICKER:
      return `[${t('chat.message.sticker')}] ${decoded.decodedContent.sticker?.name ?? ''}`.trim();
    case MESSAGE_TYPE.LOCATION:
      return `${t('chat.message.location')} ${decoded.decodedContent.location?.address ?? ''}`.trim();
    case MESSAGE_TYPE.MERGE_FORWARD:
      return (
        formatMergeForwardTitle(
          decoded.decodedContent.mergeForward?.title ?? '',
          null,
        ) || t('chat.message.mergeForward')
      );
    default:
      return t('chat.message.unsupported');
  }
}

function formatFileSize(bytes: number): string {
  if (bytes >= 1024 * 1024) return `${Math.round(bytes / 1024 / 1024)}MB`;
  if (bytes >= 1024) return `${Math.round(bytes / 1024)}KB`;
  return `${bytes}B`;
}

function CachedImage({ url, style }: { url: string; style: object }) {
  const [uri, setUri] = React.useState(url);
  React.useEffect(() => {
    if (!url) return;
    let cancelled = false;
    (async () => {
      const cached = await getCachedPath(url);
      if (cancelled) return;
      if (cached) {
        setUri(cached.startsWith('/') ? 'file: // ' + cached: cached)


        return;
      }
      const resolved = await downloadToCache(url);
      if (cancelled) return;
      setUri(resolved.startsWith('/') ? 'file: // ' + resolved: resolved)


    })();
    return () => {
      cancelled = true;
    };
  }, [url]);
  return <Image source={{ uri }} style={style} resizeMode="cover" />;
}

function saveChatToDb(userId: number) {
  const s = store.getState().chat;
  chatDb
    .save(userId, {
      chats: s.chats,
      privateMsgMaxId: s.privateMsgMaxId,
      groupMsgMaxId: s.groupMsgMaxId,
      systemMsgSeqNo: s.systemMsgSeqNo,
    })
    .catch(() => {});
}

const TIME_SEPARATOR_GAP_MS = 5 * 60 * 1000
function shouldShowMessageTimeSeparator(
  index: number,
  list: Message[],
): boolean {
  if (list.length === 0) return false;
  const cur = list[index];
  if (!cur) return false;
  const older = list[index + 1];
  if (!older) return true;
  return cur.sendTime - older.sendTime > TIME_SEPARATOR_GAP_MS;
}

export function ChatBoxScreen() {
  const initialUiState = useMemo(() => createInitialChatUiState(), []);
  const insets = useSafeAreaInsets();
  const route = useRoute<ChatBoxRoute>();
  const navigation = useNavigation();
  const stackNav =
    useNavigation<NativeStackNavigationProp<ChatStackParamList>>();
  const tabNav = useNavigation<BottomTabNavigationProp<MainTabParamList>>();
  const { chatId, type, targetId, targetMessageId } = route.params;
  const backToChat = useMemo(
    () => ({ chatId, type, targetId, targetMessageId }),
    [chatId, type, targetId, targetMessageId],
  );
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const user = useAppSelector(s => s.auth.user);
  const systemConfig = useAppSelector(s => s.system.config);
  const chat = useAppSelector(selectChatByInfo(type, targetId));
  const friend = useAppSelector(selectFriendById(targetId));
  const groupMeta = useAppSelector(selectGroupById(targetId));
  const callsEnabled = systemConfig?.appInReview !== true;
  const userId = user?.id ?? null;
  const {
    messages: hookMessages,
    loadMore,
    hasMore,
    loading: messagesLoading,
    refresh: refreshMessages,
    replaceMessage,
    removeMessage: removeMessageFromList,
  } = useChatMessages(
    chatId,
    userId,
    route.params.targetMessageId ?? undefined,
  );
  const [input, setInput] = useState('');
  const [quoteMessage, setQuoteMessage] = useState<Message | null>(null);
  const [multiSelectMode, setMultiSelectMode] = useState(false);
  const [selectedMessageIds, setSelectedMessageIds] = useState<Set<number>>(
    () => new Set(),
  );
  const [expandedTextKeys, setExpandedTextKeys] = useState<
    Record<string, boolean>
  >({});
  const [atUserIds, setAtUserIds] = useState<number[]>([]);
  const [atModalVisible, setAtModalVisible] = useState(false);
  const [groupMembers, setGroupMembers] = useState<SelectorMember[]>([]);
  const memberNameMap = useMemo(() => {
    const map: Record<number, string> = {};
    for (const member of groupMembers) {
      map[member.userId] = member.nickName;
    }
    return map;
  }, [groupMembers]);
  const [searchKeyword, setSearchKeyword] = useState(initialUiState.searchKeyword);
  const [showSearch] = useState(initialUiState.showSearch);
  const [voiceRecordVisible, setVoiceRecordVisible] = useState(false);
  const [playingAudioKey, setPlayingAudioKey] = useState<string | null>(null);
  const [showToolsPanel, setShowToolsPanel] = useState(initialUiState.showTools);
  const [isAtBottom, setIsAtBottom] = useState(initialUiState.isAtBottom);
  const [showEmojiPicker, setShowEmojiPicker] = useState(initialUiState.showEmojiPicker);
  const [isReceipt, setIsReceipt] = useState(false);
  const [highlightedMessageId, setHighlightedMessageId] = useState<
    number | null
  >(initialUiState.highlightedMessageId);
  const [previewImageUrl, setPreviewImageUrl] = useState<string | null>(null);
  const [previewVideoUrl, setPreviewVideoUrl] = useState<string | null>(null);
  const [downloadingFileUrl, setDownloadingFileUrl] = useState<string | null>(
    null,
  );
  const listRef = useRef<FlatList>(null);
const pendingScrollToMessageIdRef = useRef<number | null>
let cancelled = false;
    (async () => {
      const text = await chatDb.getDraft(userId, chatId);
      if (cancelled) return;
      setInput(transformEmoji(text ?? ''));
      setDraftReady(true);
    })();
    return () => {
      cancelled = true;
    };
  }, [chatId, userId]);

  useEffect(() => {
    if (multiSelectMode) {
      Keyboard.dismiss();
      setShowEmojiPicker(false);
      setShowToolsPanel(false);
      setIsVoiceMode(false);
    }
  }, [multiSelectMode]);

  useEffect(() => {
    if (!draftReady || !userId || !chatId) return;
    const t = setTimeout(() => {
      const trimmed = input.trim();
      if (!trimmed) {
        chatDb.deleteDraft(userId, chatId).catch(() => {});
      } else {
        chatDb.upsertDraft(userId, chatId, input).catch(() => {});
      }
    }, 450);
    return () => clearTimeout(t);
  }, [input, chatId, userId, draftReady]);

  const allMessages = (hookMessages ?? []).filter(
    m =>
      m.type !== MESSAGE_TYPE.TIP_TIME ||
      (m as Message & { sendTime?: number }).sendTime,
  );
  const messages = useMemo(() => {
    const list = searchKeyword.trim()
      ? allMessages.filter(m =>
          m.content?.toLowerCase().includes(searchKeyword.toLowerCase()),
        )
      : allMessages;
    // 若时间相，则再按 id 保证稳定顺序
    return [...list].sort((a, b) => {
      const ta = a.sendTime ?? 0;
      const tb = b.sendTime ?? 0;
      if (ta !== tb) return ta - tb;
      return (a.id ?? 0) - (b.id ?? 0);
    });
  }, [allMessages, searchKeyword]);

      const idx = messages.findIndex(m => m.id === messageId);
      if (idx < 0 || messages.length === 0) return;
      const invIdx = Math.max(
        0,
        toInvertedIndex(messages.length, idx),
      );
      const len = messages.length;
      InteractionManager.runAfterInteractions(() => {
        requestAnimationFrame(() => {
          requestAnimationFrame(() => {
            try {
              if (listRef.current && invIdx >= 0 && invIdx < len) {
                listRef.current.scrollToIndex({
                  index: invIdx,
                  animated: true,
                  viewPosition: 0.5,
                });
              }
            } catch (_) {}
          });
        });
      });
    },
    [messages],
  );

  const [groupOwnerId, setGroupOwnerId] = useState<number | null>(null);
  const [isGroupManager, setIsGroupManager] = useState(false);
  const [groupMemberCount, setGroupMemberCount] = useState<number | null>(null);
  const [groupTopMessage, setGroupTopMessage] = useState<Message | null>(null);
  const [operationSheetVisible, setOperationSheetVisible] = useState(false);
  const [operationSheetOptions, setOperationSheetOptions] = useState<
    ActionSheetOption[]
  >([]);
  const [quoteSheetVisible, setQuoteSheetVisible] = useState(false);
  const [quoteSheetItem, setQuoteSheetItem] = useState<Message | null>(null);

  const insertEmojiCode = useCallback((segment: string) => {
    setInput(prev => prev + segment);
  }, []);

  const deleteLastCharInInput = useCallback(() => {
    setInput(prev => {
      if (!prev) {
        return prev;
      }
      if (prev.endsWith(';')) {
        const lastHash = prev.lastIndexOf('#');
        if (lastHash >= 0) {
          const emojiCode = prev.substring(lastHash);
          if (/^#[^#;]+;$/.test(emojiCode)) {
            return prev.substring(0, lastHash);
          }
        }
      }
      const chars = Array.from(prev);
      if (chars.length === 0) {
        return prev;
      }
      chars.pop();
      return chars.join('');
    });
  }, []);

    const tid = groupMeta?.topMessageId;
    if (tid === undefined) return;
    if (tid === null || tid === 0) {
      setGroupTopMessageId(null);
      setGroupTopMessage(null);
      return;
    }
    if (typeof tid === 'number' && tid > 0) {
      setGroupTopMessageId(tid);
    }
  }, [type, groupMeta?.topMessageId]);

  const parseGroupMemberCount = useCallback((payload: unknown): number | null => {
    const source = payload as Record<string, unknown> | null;
    const candidates = [
      source?.memberCount,
      source?.member_count,
      source?.memberNum,
      source?.groupMemberCount,
      source?.userCount,
    ];
    for (const value of candidates) {
      if (typeof value === 'number' && Number.isFinite(value) && value >= 0) {
        return value;
      }
      if (typeof value === 'string') {
        const parsed = Number(value);
        if (Number.isFinite(parsed) && parsed >= 0) {
          return parsed;
        }
      }
    }
    return null;
  }, []);

  const parseGroupTopMessageId = useCallback((payload: unknown): number | null => {
    const source = payload as {
      topMessageId?: unknown;
      topMessage?: { id?: unknown; messageId?: unknown } | null;
    } | null;
    const direct = toSafeNumber(source?.topMessageId);
    if (direct != null && direct > 0) return direct;
    const nestedId = toSafeNumber(source?.topMessage?.id);
    if (nestedId != null && nestedId > 0) return nestedId;
    const nestedMessageId = toSafeNumber(source?.topMessage?.messageId);
    if (nestedMessageId != null && nestedMessageId > 0) return nestedMessageId;
    return null;
  }, []);

  const parseGroupTopMessage = useCallback(
    (payload: unknown): Message | null => {
      const source = payload as {
        topMessage?: GroupTopMessagePayload | null;
      } | null;
      const topMessage = source?.topMessage;
      if (!topMessage) return null;
      const messageId =
        toSafeNumber(topMessage.id) ?? toSafeNumber(topMessage.messageId);
      const messageType = toSafeNumber(topMessage.type);
      const sendId = toSafeNumber(topMessage.sendId);
      const sendTime = toSafeNumber(topMessage.sendTime);
      const status = toSafeNumber(topMessage.status);
      const readedCount = toSafeNumber(topMessage.readedCount);
      if (
        messageId == null ||
        messageType == null ||
        sendId == null ||
        sendTime == null
      ) {
        return null;
      }
      return {
        id: messageId,
        chatId,
        sendId,
        recvId: toSafeNumber(topMessage.recvId) ?? undefined,
        groupId: toSafeNumber(topMessage.groupId) ?? targetId,
        type: messageType,
        content: topMessage.content ?? '',
        sendTime,
        status: status ?? MESSAGE_STATUS.PENDING,
        selfSend: sendId === (user?.id ?? 0),
        receipt: topMessage.receipt ?? undefined,
        readedCount: readedCount ?? 0,
        senderName: topMessage.sendNickName ?? undefined,
        senderAvatar: topMessage.sendHeadImage ?? undefined,
      };
    },
    [chatId, targetId, user?.id],
  );

  const mergeGroupInfoFromFindResponse = useCallback(
    (data: {
      ownerId?: number;
      topMessageId?: number | string | null;
      topMessage?: GroupTopMessagePayload | null;
    }) => {
      setGroupOwnerId(toSafeNumber(data.ownerId) ?? null);
      const resolvedTopMessageId = parseGroupTopMessageId(data);
      setGroupTopMessageId(resolvedTopMessageId);
      const parsedTopMessage = parseGroupTopMessage(data);
      if (parsedTopMessage) {
        setGroupTopMessage(parsedTopMessage);
      } else {
        setGroupTopMessage(null);
      }
      const count = parseGroupMemberCount(data);
      if (count != null) {
        setGroupMemberCount(count);
      }
    },
    [
      parseGroupMemberCount,
      parseGroupTopMessageId,
      parseGroupTopMessage,
    ],
  );

  const fetchGroupMembers = useCallback(() => {
    if (type !== 'GROUP') return;
    Promise.all([
      groupApi.getGroupMembers(targetId),
      groupApi.getGroupMembersOnline(targetId).catch(() => ({ code: 200, data: [] as number[] })),
    ]).then(([membersRes, onlineRes]) => {
      if (membersRes.code !== 200 || !membersRes.data) return;
      const raw = membersRes.data as Array<{
        userId: number;
        nickName?: string;
        showNickName?: string | null;
        remarkNickName?: string | null;
        userName?: string;
        name?: string;
        headImage?: string | null;
        quit?: boolean;
        isManager?: boolean;
        isOwner?: boolean;
      }>;
      const selfMember = raw.find(m => m.userId === user?.id);
      setIsGroupManager(selfMember?.isManager ?? false);
      setGroupMemberCount(raw.filter(m => !m.quit).length);
      // 后端返回 { code, data: userId[] }，兼容直接返回数组
      const onlineIds = Array.isArray(onlineRes)
        ? (onlineRes as number[])
        : Array.isArray((onlineRes as { data?: number[] })?.data)
          ? ((onlineRes as { data: number[] }).data)
          : [];
      const list = raw
        .filter(m => !m.quit && m.userId !== user?.id)
        .map(m => ({
          userId: m.userId,
          nickName:
            (m.remarkNickName && m.remarkNickName.trim()) ||
            (m.showNickName && m.showNickName.trim()) ||
            (m.nickName && m.nickName.trim()) ||
            (m.userName && m.userName.trim()) ||
            (m.name && m.name.trim()) ||
            t('common.userWithId', { id: m.userId }),
          headImage: m.headImage ?? null,
          online: onlineIds.includes(m.userId),
        }));
      setGroupMembers(list);
    });
  }, [type, targetId, user?.id, t]);

  useEffect(() => {
    if (type === 'GROUP') {
      setGroupTopMessageId(null);
      setGroupTopMessage(null);
      groupApi.getGroupInfo(targetId).then(r => {
        if (r.code === 200 && r.data) {
          mergeGroupInfoFromFindResponse(
            r.data as {
              ownerId?: number;
              topMessageId?: number | string | null;
              topMessage?: GroupTopMessagePayload | null;
            },
          );
        }
      });
      fetchGroupMembers();
    }
  }, [
    type,
    targetId,
    fetchGroupMembers,
    mergeGroupInfoFromFindResponse,
  ]);

  useEffect(() => {
    let cancelled = false;
    if (type !== 'GROUP' || groupTopMessageId == null || !user?.id) {
      setGroupTopMessage(null);
      return () => {
        cancelled = true;
      };
    }

    const inMemory = messages.find(m => m.id === groupTopMessageId) ?? null;
    if (inMemory) {
      setGroupTopMessage(inMemory);
      return () => {
        cancelled = true;
      };
    }

    chatDb
      .getMessageById(user.id, chatId, groupTopMessageId)
      .then(message => {
        if (!cancelled) {
          setGroupTopMessage(message);
        }
      })
      .catch(() => {
        if (!cancelled) {
          setGroupTopMessage(null);
        }
      });

    return () => {
      cancelled = true;
    };
  }, [type, groupTopMessageId, messages, user?.id, chatId]);

  // 收到群成员变更类 TIP_TEXT时主动刷新成员列表与人数
  useEffect(() => {
    if (type !== 'GROUP') return;
    const cid = getChatId('GROUP', targetId);
    const unsub = subscribeMessage(cid, msg => {
      if (msg.type !== MESSAGE_TYPE.TIP_TEXT) return;
      const raw = (msg.content ?? '').trim();
      if (!raw.startsWith('{')) return;
      try {
        const obj = JSON.parse(raw) as { key?: string };
        const key = typeof obj.key === 'string' ? obj.key : '';
        if (
          key === 'tip.group.invite' ||
          key === 'tip.group.quit' ||
          key === 'tip.group.remove' ||
          key === 'tip.group.joinByCard' ||
          key === 'tip.group.joinByQr' ||
          key === 'tip.group.addManager' ||
          key === 'tip.group.removeManager' ||
          key === 'tip.group.disband'
        ) {
          fetchGroupMembers();
        }
      } catch {
      const chatInfo = { type, targetId };
      dispatch(resetUnreadCount(chatInfo));
      dispatch(resetAtMessage(chatInfo));
      refreshMessages();
      if (type === 'PRIVATE') {
        messageApi.readedPrivateMessage(targetId).catch(() => {});
      } else if (type === 'GROUP') {
        messageApi.readedGroupMessage(targetId).catch(() => {});
        groupApi
          .getGroupInfo(targetId)
          .then(r => {
            if (r.code === 200 && r.data) {
              mergeGroupInfoFromFindResponse(
                r.data as {
                  ownerId?: number;
                  topMessageId?: number | string | null;
                  topMessage?: GroupTopMessagePayload | null;
                },
              );
            }
          })
          .catch(() => {});
        fetchGroupMembers();
      }
      return () => {
        void audioPlayer.stopPlayer().catch(() => {});
        audioPlayer.removePlayBackListener();
        setPlayingAudioKey(null);
      };
    }, [
      type,
      targetId,
      dispatch,
      refreshMessages,
      mergeGroupInfoFromFindResponse,
      fetchGroupMembers,
    ]),
  );

  useEffect(() => {
    if (!targetMessageId || !messages.length) return;
    if (prevChatIdRef.current !== chatId) {
      prevChatIdRef.current = chatId;
      scrolledToTargetRef.current = null;
    }
    if (scrolledToTargetRef.current === targetMessageId) return;
    const idx = messages.findIndex(m => m.id === targetMessageId);
    if (idx < 0) return;
    scrolledToTargetRef.current = targetMessageId;
    setHighlightedMessageId(targetMessageId);
    pendingScrollToMessageIdRef.current = targetMessageId;
    const clearTimer = setTimeout(() => setHighlightedMessageId(null), 2500);
    const delays = [100, 350, 600, 1000, 1600];
    const timers = delays.map(delay =>
      setTimeout(() => {
        if (pendingScrollToMessageIdRef.current === targetMessageId) {
          safeScrollToMessage(targetMessageId);
          if (delay === 1600) pendingScrollToMessageIdRef.current = null;
        }
      }, delay),
    );
    return () => {
      clearTimeout(clearTimer);
      timers.forEach(t => clearTimeout(t));
    };
  }, [targetMessageId, messages, safeScrollToMessage, chatId]);

  const sendText = async () => {
    const text = unicodeToEmojiCodes(input.trim());
    if ((!text && atUserIds.length === 0) || !user) return;
    setInput('');
    if (userId) {
      chatDb.deleteDraft(userId, chatId).catch(() => {});
    }
    const quoteId = quoteMessage?.id ?? undefined;
    const atIds = atUserIds.length ? atUserIds : undefined;
    const receipt = type === 'GROUP' && isReceipt;
    setQuoteMessage(null);
    setAtUserIds([]);
    setIsReceipt(false);
    const chatInfo = { type, targetId };
    const tmpId = generateTmpId();
    const receiptPrefix = receipt ? t('chat.box.receiptPlaceholder') : '';
    const finalContent = receiptPrefix + text;
    const tmpMessage: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: user.id,
      type: MESSAGE_TYPE.TEXT,
      content: finalContent,
      sendTime: Date.now(),
      status: MESSAGE_STATUS.SENDING,
      selfSend: true,
      atUserIds: atIds?.length ? atIds.join(',') : undefined,
      receipt: receipt || undefined,
      quoteMessage: quoteMessage
        ? {
            id: quoteMessage.id,
            chatId: '',
            sendId: quoteMessage.sendId,
            type: quoteMessage.type,
            content: quoteMessage.content,
            sendTime: quoteMessage.sendTime,
            status: quoteMessage.status,
            selfSend: false,
            senderName: quoteMessage.senderName,
            senderAvatar: quoteMessage.senderAvatar,
          }
        : undefined,
    };
    dispatch(
      openChat({
        type,
        targetId,
        showName: chat?.showName ?? '',
        headImage: chat?.headImage ?? null,
        isDnd: chat?.isDnd ?? false,
        isTop: chat?.isTop ?? false,
      }),
    );
    // 不调用 prependMessage，由 emitMessage 触发 useChatMessages 订阅统一加入列表，避免重复
    dispatch(
      insertMessage({
        message: tmpMessage,
        chatInfo,
        options: { currentUserId: user.id },
      }),
    );
    dispatch(moveChatToTop(chatInfo));
    chatDb.insertMessages(user.id, chatId, [tmpMessage]).catch(() => {});
    emitMessage(chatId, tmpMessage);
    try {
      if (type === 'PRIVATE') {
        const res = await messageApi.sendPrivateMessage({
          recvId: targetId,
          content: finalContent,
          type: MESSAGE_TYPE.TEXT,
          quoteMessageId: quoteId,
        });
        if (res.code === 200 && res.data) {
          const d =
            res.data as import('../../services/api/message').SendMessageResult;
          // 使用服务器返回的 sendTime，确保时间源统一
          const changes: Partial<Message> = {
            tmpId,
            id: d.id,
            status: d.status,
            sendTime: d.sendTime,
          };
          if (d.quoteMessage) {
            changes.quoteMessage = {
              id: d.quoteMessage.id ?? 0,
              chatId: '',
              sendId: d.quoteMessage.sendId ?? 0,
              type: d.quoteMessage.type ?? MESSAGE_TYPE.TEXT,
              content: d.quoteMessage.content ?? '',
              sendTime: 0,
              status: d.quoteMessage.status ?? MESSAGE_STATUS.PENDING,
              selfSend: false,
              senderName: d.quoteMessage.sendNickName ?? undefined,
              senderAvatar: d.quoteMessage.sendHeadImage ?? undefined,
            };
          }
          dispatch(updateMessage({ chatInfo, changes }));
          chatDb
            .updateMessage(
              user.id,
              chatId,
              chatDb.getMessageKey({ tmpId, id: 0 }),
              changes,
            )
            .catch(() => {});
          emitMessageUpdate(chatId, tmpId, changes);
          replaceMessage(tmpId, changes);
        } else {
          dispatch(
            updateMessage({
              chatInfo,
              changes: { tmpId, status: MESSAGE_STATUS.FAILED },
            }),
          );
          replaceMessage(tmpId, { status: MESSAGE_STATUS.FAILED });
        }
      } else if (type === 'GROUP') {
        const res = await messageApi.sendGroupMessage({
          groupId: targetId,
          content: finalContent,
          type: MESSAGE_TYPE.TEXT,
          quoteMessageId: quoteId,
          atUserIds: atIds,
          receipt,
        });
        if (res.code === 200 && res.data) {
          const d =
            res.data as import('../../services/api/message').SendMessageResult;
          // 使用服务器返回的 sendTime，确保时间源统一
          const changes: Partial<Message> = {
            tmpId,
            id: d.id,
            status: d.status,
            sendTime: d.sendTime,
          };
          if (d.quoteMessage) {
            changes.quoteMessage = {
              id: d.quoteMessage.id ?? 0,
              chatId: '',
              sendId: d.quoteMessage.sendId ?? 0,
              type: d.quoteMessage.type ?? MESSAGE_TYPE.TEXT,
              content: d.quoteMessage.content ?? '',
              sendTime: 0,
              status: d.quoteMessage.status ?? MESSAGE_STATUS.PENDING,
              selfSend: false,
              senderName: d.quoteMessage.sendNickName ?? undefined,
              senderAvatar: d.quoteMessage.sendHeadImage ?? undefined,
            };
          }
          dispatch(updateMessage({ chatInfo, changes }));
          chatDb
            .updateMessage(
              user.id,
              chatId,
              chatDb.getMessageKey({ tmpId, id: 0 }),
              changes,
            )
            .catch(() => {});
          emitMessageUpdate(chatId, tmpId, changes);
          replaceMessage(tmpId, changes);
        } else {
          dispatch(
            updateMessage({
              chatInfo,
              changes: { tmpId, status: MESSAGE_STATUS.FAILED },
            }),
          );
          replaceMessage(tmpId, { status: MESSAGE_STATUS.FAILED });
        }
      }
      saveChatToDb(user.id);
    } catch {
      dispatch(
        updateMessage({
          chatInfo,
          changes: { tmpId, status: MESSAGE_STATUS.FAILED },
        }),
      );
      replaceMessage(tmpId, { status: MESSAGE_STATUS.FAILED });
    }
    // inverted 列表使用 offset=0 即为底部
    setTimeout(() => scrollToBottom(true), 100);
  };

  const sendStickerMessage = async (sticker: StickerJsonContent) => {
    if (!user) {
      return;
    }
    const contentStr = JSON.stringify(sticker);
    const chatInfo = { type, targetId };
    const tmpId = generateTmpId();
    const tmpMessage: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: user.id,
      type: MESSAGE_TYPE.STICKER,
      content: contentStr,
      sendTime: Date.now(),
      status: MESSAGE_STATUS.SENDING,
      selfSend: true,
    };
    dispatch(
      openChat({
        type,
        targetId,
        showName: chat?.showName ?? '',
        headImage: chat?.headImage ?? null,
        isDnd: chat?.isDnd ?? false,
        isTop: chat?.isTop ?? false,
      }),
    );
    dispatch(
      insertMessage({
        message: tmpMessage,
        chatInfo,
        options: { currentUserId: user.id },
      }),
    );
    dispatch(moveChatToTop(chatInfo));
    chatDb.insertMessages(user.id, chatId, [tmpMessage]).catch(() => {});
    emitMessage(chatId, tmpMessage);
    try {
      if (type === 'PRIVATE') {
        const res = await messageApi.sendPrivateMessage({
          recvId: targetId,
          content: contentStr,
          type: MESSAGE_TYPE.STICKER,
        });
        if (res.code === 200 && res.data) {
          const d =
            res.data as import('../../services/api/message').SendMessageResult;
          const changes: Partial<Message> = {
            tmpId,
            id: d.id,
            status: d.status,
            sendTime: d.sendTime,
          };
          if (d.quoteMessage) {
            changes.quoteMessage = {
              id: d.quoteMessage.id ?? 0,
              chatId: '',
              sendId: d.quoteMessage.sendId ?? 0,
              type: d.quoteMessage.type ?? MESSAGE_TYPE.TEXT,
              content: d.quoteMessage.content ?? '',
              sendTime: 0,
              status: d.quoteMessage.status ?? MESSAGE_STATUS.PENDING,
              selfSend: false,
              senderName: d.quoteMessage.sendNickName ?? undefined,
              senderAvatar: d.quoteMessage.sendHeadImage ?? undefined,
            };
          }
          dispatch(updateMessage({ chatInfo, changes }));
          chatDb
            .updateMessage(
              user.id,
              chatId,
              chatDb.getMessageKey({ tmpId, id: 0 }),
              changes,
            )
            .catch(() => {});
          emitMessageUpdate(chatId, tmpId, changes);
          replaceMessage(tmpId, changes);
        } else {
          dispatch(
            updateMessage({
              chatInfo,
              changes: { tmpId, status: MESSAGE_STATUS.FAILED },
            }),
          );
          replaceMessage(tmpId, { status: MESSAGE_STATUS.FAILED });
        }
      } else if (type === 'GROUP') {
        const res = await messageApi.sendGroupMessage({
          groupId: targetId,
          content: contentStr,
          type: MESSAGE_TYPE.STICKER,
        });
        if (res.code === 200 && res.data) {
          const d =
            res.data as import('../../services/api/message').SendMessageResult;
          const changes: Partial<Message> = {
            tmpId,
            id: d.id,
            status: d.status,
            sendTime: d.sendTime,
          };
          if (d.quoteMessage) {
            changes.quoteMessage = {
              id: d.quoteMessage.id ?? 0,
              chatId: '',
              sendId: d.quoteMessage.sendId ?? 0,
              type: d.quoteMessage.type ?? MESSAGE_TYPE.TEXT,
              content: d.quoteMessage.content ?? '',
              sendTime: 0,
              status: d.quoteMessage.status ?? MESSAGE_STATUS.PENDING,
              selfSend: false,
              senderName: d.quoteMessage.sendNickName ?? undefined,
              senderAvatar: d.quoteMessage.sendHeadImage ?? undefined,
            };
          }
          dispatch(updateMessage({ chatInfo, changes }));
          chatDb
            .updateMessage(
              user.id,
              chatId,
              chatDb.getMessageKey({ tmpId, id: 0 }),
              changes,
            )
            .catch(() => {});
          emitMessageUpdate(chatId, tmpId, changes);
          replaceMessage(tmpId, changes);
        } else {
          dispatch(
            updateMessage({
              chatInfo,
              changes: { tmpId, status: MESSAGE_STATUS.FAILED },
            }),
          );
          replaceMessage(tmpId, { status: MESSAGE_STATUS.FAILED });
        }
      }
      saveChatToDb(user.id);
    } catch {
      dispatch(
        updateMessage({
          chatInfo,
          changes: { tmpId, status: MESSAGE_STATUS.FAILED },
        }),
      );
      replaceMessage(tmpId, { status: MESSAGE_STATUS.FAILED });
    }
    setTimeout(() => scrollToBottom(true), 100);
  };

  const sendMediaMessage = (
    messageType: number,
    getContent: (onProgress: (percent: number) => void) => Promise<string>,
    let q: Message | null | undefined;
    if (quoteOverride === undefined) {
      q = quoteMessage;
      setQuoteMessage(null);
    } else {
      q = quoteOverride;
    }
    const quoteId = q?.id && q.id > 0 ? q.id : undefined;
    const quoteEmbed: Message | undefined = q
      ? {
          id: q.id,
          chatId: '',
          sendId: q.sendId,
          type: q.type,
          content: q.content ?? '',
          sendTime: q.sendTime,
          status: q.status,
          selfSend: false,
          senderName: q.senderName,
          senderAvatar: q.senderAvatar,
        }
      : undefined;
    const chatInfo = { type, targetId };
    const tmpId = generateTmpId();
    const tmpMessage: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: user.id,
      type: messageType,
      content: '',
      sendTime: Date.now(),
      status: MESSAGE_STATUS.SENDING,
      selfSend: true,
      quoteMessageId: quoteId,
      quoteMessage: quoteEmbed,
      localPath: localMediaUri ?? null,
    };
    dispatch(
      openChat({
        type,
        targetId,
        showName: chat?.showName ?? '',
        headImage: chat?.headImage ?? null,
        isDnd: chat?.isDnd ?? false,
        isTop: chat?.isTop ?? false,
      }),
    );
    // 不调用 prependMessage，由 emitMessage 触发 useChatMessages 订阅统一加入列表，避免重复
    dispatch(
      insertMessage({
        message: tmpMessage,
        chatInfo,
        options: { currentUserId: user.id },
      }),
    );
    dispatch(moveChatToTop(chatInfo));
    chatDb.insertMessages(user.id, chatId, [tmpMessage]).catch(() => {});
    emitMessage(chatId, tmpMessage);
    setUploadProgress(prev => ({ ...prev, [tmpId]: 0 }));
    return (async () => {
      const reportProgress = (percent: number) => {
        setUploadProgress(prev => ({ ...prev, [tmpId]: percent }));
      };
      try {
        const content = await getContent(reportProgress);
        if (type === 'PRIVATE') {
          const res = await messageApi.sendPrivateMessage({
            recvId: targetId,
            content,
            type: messageType,
            quoteMessageId: quoteId,
          });
          if (res.code === 200 && res.data) {
            const d =
              res.data as import('../../services/api/message').SendMessageResult;
            // 使用服务器返回的 sendTime，确保时间源统一
            const changes = {
              tmpId,
              id: d.id,
              status: d.status,
              content,
              sendTime: d.sendTime,
            };
            dispatch(updateMessage({ chatInfo, changes }));
            chatDb
              .updateMessage(
                user.id,
                chatId,
                chatDb.getMessageKey({ tmpId, id: 0 }),
                changes,
              )
              .catch(() => {});
            emitMessageUpdate(chatId, tmpId, changes);
            replaceMessage(tmpId, { ...changes, localPath: null });
          } else {
            const failedChanges = {
              tmpId,
              status: MESSAGE_STATUS.FAILED,
              localPath: localMediaUri ?? null,
            };
            dispatch(
              updateMessage({
                chatInfo,
                changes: failedChanges,
              }),
            );
            replaceMessage(tmpId, failedChanges);
            emitMessageUpdate(chatId, tmpId, failedChanges);
            chatDb
              .updateMessage(
                user.id,
                chatId,
                chatDb.getMessageKey({ tmpId, id: 0 }),
                failedChanges,
              )
              .catch(() => {});
          }
        } else {
          const res = await messageApi.sendGroupMessage({
            groupId: targetId,
            content,
            type: messageType,
            quoteMessageId: quoteId,
          });
          if (res.code === 200 && res.data) {
            const d =
              res.data as import('../../services/api/message').SendMessageResult;
            // 使用服务器返回的 sendTime，确保时间源统一
            const changes = {
              tmpId,
              id: d.id,
              status: d.status,
              content,
              sendTime: d.sendTime,
            };
            dispatch(updateMessage({ chatInfo, changes }));
            chatDb
              .updateMessage(
                user.id,
                chatId,
                chatDb.getMessageKey({ tmpId, id: 0 }),
                changes,
              )
              .catch(() => {});
            emitMessageUpdate(chatId, tmpId, changes);
            replaceMessage(tmpId, { ...changes, localPath: null });
          } else {
            const failedChanges = {
              tmpId,
              status: MESSAGE_STATUS.FAILED,
              localPath: localMediaUri ?? null,
            };
            dispatch(
              updateMessage({
                chatInfo,
                changes: failedChanges,
              }),
            );
            replaceMessage(tmpId, failedChanges);
            emitMessageUpdate(chatId, tmpId, failedChanges);
            chatDb
              .updateMessage(
                user.id,
                chatId,
                chatDb.getMessageKey({ tmpId, id: 0 }),
                failedChanges,
              )
              .catch(() => {});
          }
        }
        saveChatToDb(user.id);
      } catch {
        const failedChanges = {
          tmpId,
          status: MESSAGE_STATUS.FAILED,
          localPath: localMediaUri ?? null,
        };
        dispatch(
          updateMessage({
            chatInfo,
            changes: failedChanges,
          }),
        );
        replaceMessage(tmpId, failedChanges);
        emitMessageUpdate(chatId, tmpId, failedChanges);
        chatDb
          .updateMessage(
            user.id,
            chatId,
            chatDb.getMessageKey({ tmpId, id: 0 }),
            failedChanges,
          )
          .catch(() => {});
      } finally {
        setUploadProgress(prev => {
          const next = { ...prev };
          delete next[tmpId];
          return next;
        });
      }
      // 发送媒体消息后，避免将历史消息“拉下来”
      setTimeout(() => scrollToBottom(true), 100);
    })();
  };

      const paths = await openChatPhotoMulti();
      const q = quoteMessage;
      setQuoteMessage(null);
      for (let i = 0; i < paths.length; i++) {
        const uri = paths[i];
        await sendMediaMessage(
          MESSAGE_TYPE.IMAGE,
          async onProgress => {
            const { originUrl, thumbUrl } = await uploadImage(
              uri,
              { thumbSize: 400 },
              onProgress,
            );
            return JSON.stringify({ url: originUrl, thumbUrl, originUrl });
          },
          i === 0 ? q : null,
          uri,
        );
      }
    } catch {
  const sendImageFromCamera = async () => {
    const cameraOk = await requestCamera();
    if (!cameraOk) {
      Toast.show(t('permission.cameraRequired'), { type: 'info' });
      return;
    }
    try {
      const path = await openChatCameraPhoto();
      if (!path) return;
      await sendMediaMessage(
        MESSAGE_TYPE.IMAGE,
        async onProgress => {
          const { originUrl, thumbUrl } = await uploadImage(
            path,
            { thumbSize: 400 },
            onProgress,
          );
          return JSON.stringify({ url: originUrl, thumbUrl, originUrl });
        },
        undefined,
        path,
      );
    } catch {
  const sendFile = async () => {
    if (Platform.OS === 'android') {
      const api = typeof Platform.Version === 'number' ? Platform.Version : 0;
      if (api < 33) {
        const ok = await requestReadMedia('image');
        if (!ok) {
          Toast.show(t('permission.albumRequired'), { type: 'info' });
          return;
        }
      }
    }
    let pick: (cb: (uri: string, name?: string, size?: number) => void) => void;
    try {
      const DocumentPicker = require('react-native-document-picker').default;
      pick = (cb: (uri: string, name?: string, size?: number) => void) => {
        DocumentPicker.pick({
          type: ['application/*', 'image/*', 'video/*'],
          copyTo: 'cachesDirectory',
        })
          .then(
            (
              res: {
                fileCopyUri?: string;
                uri?: string;
                name?: string;
                size?: number;
              }[],
            ) => {
              const f = res?.[0];
              if (f) cb(f.fileCopyUri ?? f.uri ?? '', f.name, f.size);
            },
          )
          .catch(() => {});
      };
    } catch {
      Toast.show(t('chat.box.installDocumentPicker'), { type: 'info' });
      return;
    }
    pick((uri: string, fileName?: string, fileSize?: number) => {
      sendMediaMessage(
        MESSAGE_TYPE.FILE,
        async onProgress => {
          const fileUrl = await uploadFile(uri, fileName, onProgress);
          return JSON.stringify({
            url: fileUrl,
            name: fileName ?? t('common.file'),
            size: fileSize ?? 0,
          });
        },
        undefined,
        uri,
      );
    });
  };

      const path = await openChatVideoSingle();
      if (!path) return;
      await sendMediaMessage(
        MESSAGE_TYPE.VIDEO,
        async onProgress => {
          const uploaded = await uploadVideo(path, onProgress);
          return JSON.stringify({
            url: uploaded.videoUrl,
            videoUrl: uploaded.videoUrl,
            coverUrl: uploaded.coverUrl,
          });
        },
        undefined,
        path,
      );
    } catch {
  const sendLocationMessage = async () => {
    showAppStoreExperience();
    return;
    const locationOk = await requestLocation();
    if (!locationOk) {
      Toast.show(t('permission.locationMessage'), { type: 'info' });
      return;
    }
    try {
      const coords = await new Promise<{
        latitude: number;
        longitude: number;
        accuracy?: number;
      }>((resolve, reject) => {
        const geolocation = (
          globalThis as unknown as {
            navigator?: {
              geolocation?: {
                getCurrentPosition: (
                  success: (position: {
                    coords: {
                      latitude: number;
                      longitude: number;
                      accuracy?: number;
                    };
                  }) => void,
                  error: (error: unknown) => void,
                  options?: {
                    enableHighAccuracy?: boolean;
                    timeout?: number;
                    maximumAge?: number;
                  },
                ) => void;
              };
            };
          }
        ).navigator?.geolocation;
        if (!geolocation?.getCurrentPosition) {
          reject(new Error('geolocation_unavailable'));
          return;
        }
        geolocation.getCurrentPosition(
          position => {
            resolve(position.coords);
          },
          reject,
          { enableHighAccuracy: true, timeout: 12000, maximumAge: 10000 },
        );
      });
      const latitude = Number(coords.latitude);
      const longitude = Number(coords.longitude);
      if (!Number.isFinite(latitude) || !Number.isFinite(longitude)) {
        Toast.show(t('chat.box.downloadFailed'), { type: 'info' });
        return;
      }
      const latFixed = Number(latitude.toFixed(6));
      const lngFixed = Number(longitude.toFixed(6));
      await sendMediaMessage(MESSAGE_TYPE.LOCATION, async () =>
        JSON.stringify({
          name: t('chat.message.location'),
          address: `${latFixed},${lngFixed}`,
          latitude: latFixed,
          longitude: lngFixed,
          accuracy:
            typeof coords.accuracy === 'number'
              ? Number(coords.accuracy.toFixed(2))
              : undefined,
        }),
      );
    } catch {
      Toast.show(t('chat.box.downloadFailed'), { type: 'error' });
    }
  };

  const onVoiceRecordSend = (result: VoiceRecordResult) => {
    setVoiceRecordVisible(false);
    const { path, durationSec } = result;
    sendMediaMessage(
      MESSAGE_TYPE.AUDIO,
      async onProgress => {
        const fileUrl = await uploadFile(path, 'voice.m4a', onProgress);
        return JSON.stringify({
          url: fileUrl,
          duration: Math.round(durationSec),
        });
      },
      undefined,
      path,
    );
  };

  const exitMultiSelect = useCallback(() => {
    setMultiSelectMode(false);
    setSelectedMessageIds(new Set());
  }, []);

  const deleteSelectedMessages = useCallback(() => {
    const picked = messages.filter(
      m =>
        m.id &&
        m.id > 0 &&
        selectedMessageIds.has(m.id) &&
        isMultiSelectSelectableType(m.type),
    );
    if (picked.length === 0) {
      Toast.show(t('chat.box.multiSelectNone'), { type: 'info' });
      return;
    }
    Alert.alert(
      t('chat.box.deleteSelectedTitle'),
      t('chat.box.deleteSelectedConfirm', { count: picked.length }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t([
            'chat.box.multiSelectDelete',
            'chat.box.MultiSelectDelete',
          ]),
          style: 'destructive',
          onPress: () => {
            if (!user?.id) return;
            void (async () => {
              for (const m of picked) {
                if (m.id) {
                  await chatDb.deleteMessage(user.id, chatId, m.id);
                  removeMessageFromList(m.id);
                }
              }
              exitMultiSelect();
            })();
          },
        },
      ],
    );
  }, [
    messages,
    selectedMessageIds,
    user?.id,
    chatId,
    removeMessageFromList,
    exitMultiSelect,
    t,
  ]);

  const forwardSelectedMessages = useCallback(() => {
    const picked = messages.filter(
      m =>
        m.id &&
        m.id > 0 &&
        selectedMessageIds.has(m.id) &&
        isMultiSelectSelectableType(m.type),
    );
    const sorted = [...picked].sort((a, b) => {
      const ta = a.sendTime ?? 0;
      const tb = b.sendTime ?? 0;
      if (ta !== tb) return ta - tb;
      return (a.id ?? 0) - (b.id ?? 0);
    });
    if (sorted.length === 0) {
      Toast.show(t('chat.box.multiSelectNone'), { type: 'info' });
      return;
    }
    setForwardMessages(messagesToForwardItems(sorted));
    exitMultiSelect();
    stackNav.navigate('ContactSelector', {
      type: 'forward_message',
      targetId,
    });
  }, [
    messages,
    selectedMessageIds,
    exitMultiSelect,
    stackNav,
    targetId,
    t,
  ]);

  const mergeForwardSelectedMessages = useCallback(() => {
    const picked = messages.filter(
      m =>
        m.id &&
        m.id > 0 &&
        selectedMessageIds.has(m.id) &&
        isMultiSelectSelectableType(m.type),
    );
    const sorted = [...picked].sort((a, b) => (a.id ?? 0) - (b.id ?? 0));
    if (sorted.length === 0) {
      Toast.show(t('chat.box.multiSelectNone'), { type: 'info' });
      return;
    }
const titleObj =
      type === 'GROUP'
        ? {
            key: 'merge.title.groupChatHistory',
            params: [chat?.showName ?? ''],
          }
        : {
            key: 'merge.title.privateChatHistory',
            params: [
              chat?.showName ?? '',
              user?.nickName ?? user?.userName ?? '',
            ],
          };
    const title = JSON.stringify(titleObj);
    const content = buildMergeForwardContent(
      sorted,
      { chatTitle: title, chatType: type === 'GROUP' ? 'GROUP' : 'PRIVATE' },
      m => {
        let nick = '';
        if (m.selfSend) nick = user?.nickName ?? user?.userName ?? '';
        else if (type === 'GROUP')
          nick =
            memberNameMap[m.sendId] ?? m.senderName ?? String(m.sendId);
        else
          nick =
            friend?.remarkNickName ??
            friend?.nickName ??
            m.senderName ??
            '';
        let head = '';
        if (m.selfSend) head = user?.headImage ?? '';
        else if (type === 'GROUP')
          head =
            groupMembers.find(x => x.userId === m.sendId)?.headImage ??
            m.senderAvatar ??
            '';
        else head = friend?.headImage ?? m.senderAvatar ?? '';
        return { nick, head };
      },
    );
    setForwardState(
      [{ type: MESSAGE_TYPE.MERGE_FORWARD, content }],
      'merge_forward',
    );
    exitMultiSelect();
    stackNav.navigate('ContactSelector', {
      type: 'forward_message',
      targetId,
    });
  }, [
    messages,
    selectedMessageIds,
    type,
    chat?.showName,
    user,
    memberNameMap,
    groupMembers,
    friend,
    exitMultiSelect,
    stackNav,
    targetId,
    t,
  ]);

  const scrollToBottom = useCallback((animated = false) => {
    listRef.current?.scrollToOffset({ offset: 0, animated });
  }, []);

  const decodedMessageMap = useMemo(() => {
    const map = new Map<string, ReturnType<typeof decodeMessageContent>>();
    for (const message of invertedMessages) {
      const stableKey = String(message.id ?? message.tmpId ?? message.sendTime);
      map.set(stableKey, decodeMessageContent(message));
    }
    return map;
  }, [invertedMessages]);

  const lastAtBottomRef = useRef(true);
  const viewabilityConfigRef = useRef({
    itemVisiblePercentThreshold: 30,
  });
  const onViewableItemsChangedRef = useRef(
    ({ viewableItems }: { viewableItems: Array<ViewToken> }) => {
      let minVisibleIndex = Number.MAX_SAFE_INTEGER;
      for (const item of viewableItems) {
        if (typeof item.index === 'number' && item.index >= 0) {
          minVisibleIndex = Math.min(minVisibleIndex, item.index);
        }
      }
      if (minVisibleIndex === Number.MAX_SAFE_INTEGER) return;
      const atBottomByIndex = minVisibleIndex <= 3;
      if (atBottomByIndex !== lastAtBottomRef.current) {
        lastAtBottomRef.current = atBottomByIndex;
        setIsAtBottom(atBottomByIndex);
      }
    },
  );
  const onScroll = useCallback((e: NativeSyntheticEvent<NativeScrollEvent>) => {
    const offsetY = e.nativeEvent.contentOffset.y;
    const atBottom = isAtBottomByOffset(offsetY);
    if (atBottom !== lastAtBottomRef.current) {
      lastAtBottomRef.current = atBottom;
      setIsAtBottom(atBottom);
    }
  }, []);

  const chatInfo = { type, targetId };
  const isOwner = type === 'GROUP' && groupOwnerId === user?.id;
  const isManager = type === 'GROUP' && isGroupManager;

  const onPressUserCard = useCallback(
    (item: Message) => {
      const parsed = decodeMessageContent(item).decodedContent.userCard as
        | ({ userId?: number } & Record<string, unknown>)
        | undefined;
      const uid = Number(parsed?.userId ?? 0);
      if (!uid) return;
      // 这里跳到好友详情
      tabNav.navigate('Friend', {
        screen: 'FriendDetail',
        params: { friendId: uid, backToChat },
      } as never);
    },
    [backToChat, tabNav],
  );

  const onPressGroupCard = useCallback(
    (item: Message) => {
      const parsed = decodeMessageContent(item).decodedContent.groupCard as
        | ({ groupId?: number } & Record<string, unknown>)
        | undefined;
      const gid = Number(parsed?.groupId ?? 0);
      if (!gid) return;
      tabNav.navigate('Group', {
        screen: 'GroupDetail',
        params: { groupId: gid, backToChat },
      } as never);
    },
    [backToChat, tabNav],
  );

  const onPressRtCall = useCallback(() => {
    showAppStoreExperience();
  }, []);

  const resolvedGroupMemberCount =
    type === 'GROUP'
      ? groupMemberCount ??
        (groupMembers.length > 0 ? groupMembers.length + 1 : null)
      : null;
  const chatTitle =
    type === 'PRIVATE' && friend
      ? friend.remarkNickName ||
        friend.nickName ||
        friend.userName ||
        chat?.showName ||
        t('chat.box.private')
      : (() => {
          const baseTitle =
            chat?.showName ??
            (type === 'PRIVATE'
              ? t('chat.box.private')
              : type === 'GROUP'
              ? t('chat.box.group')
              : t('chat.box.system'));
          if (
            type === 'GROUP' &&
            resolvedGroupMemberCount != null &&
            resolvedGroupMemberCount > 0
          ) {
            return `${baseTitle}(${resolvedGroupMemberCount})`;
          }
          return baseTitle;
        })();

  const chatTitleElement =
    type === 'GROUP' && resolvedGroupMemberCount != null && resolvedGroupMemberCount > 0 ? (
      <View style={{ flexDirection: 'row', alignItems: 'center', maxWidth: '70%' }}>
        <Text
          style={[styles.headerTitle, { maxWidth: '80%' }]}
          numberOfLines={1}
          ellipsizeMode="tail"
        >
          {chat?.showName ?? t('chat.box.group')}
        </Text>
        <Text style={styles.headerTitle}>
          {`(${resolvedGroupMemberCount})`}
        </Text>
      </View>
    ) : null;

  return (
    <KeyboardAvoidingView
      style={styles.container}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={0}
    >
      <View style={{ paddingTop: insets.top, backgroundColor: colors.card }}>
        <NavHeader
          title={
            multiSelectMode
              ? undefined
              : chatTitleElement
              ? undefined
              : chatTitle
          }
          titleElement={
            multiSelectMode ? (
              <Text style={styles.headerTitle} numberOfLines={1}>
                {t('chat.box.selectedCount', {
                  count: selectedMessageIds.size,
                })}
              </Text>
            ) : (
              chatTitleElement
            )
          }
          onBack={() =>
            multiSelectMode ? exitMultiSelect() : navigation.goBack()
          }
          rightElement={
            multiSelectMode ? undefined : (
              <TouchableOpacity
                onPress={() => {
                  if (type === 'PRIVATE') {
                    tabNav.navigate('Friend', {
                      screen: 'FriendDetail',
                      params: { friendId: targetId, backToChat },
                    });
                  } else if (type === 'GROUP') {
                    tabNav.navigate('Group', {
                      screen: 'GroupDetail',
                      params: { groupId: targetId, backToChat },
                    });
                  }
                }}
              >
                <IconFontFallback name="more" size={22} color={colors.text} />
              </TouchableOpacity>
            )
          }
        />
      </View>
      {showSearch ? (
        <View style={styles.searchBar}>
          <ThemedTextInput
            style={styles.searchInput}
            value={searchKeyword}
            onChangeText={setSearchKeyword}
            placeholder={t('chat.box.searchPlaceholder')}
            autoFocus
          />
        </View>
      ) : null}
      {type === 'GROUP' && groupTopMessageId != null
        ? (() => {
            const topMsg = groupTopMessage;
            if (!topMsg) return null;
            const preview = getTopMessagePreviewText(topMsg, t);
            return (
              <View style={styles.topMessageBar}>
                <IconFont name="pin" size={18} color={colors.primary} />
                <TouchableOpacity
                  style={styles.topMessageBarContent}
                  onPress={() => {
                    setHighlightedMessageId(topMsg.id!);
                    safeScrollToMessage(topMsg.id!);
                    setTimeout(() => setHighlightedMessageId(null), 2500);
                  }}
                  activeOpacity={0.7}
                >
                  <Text
                    style={styles.topMessageBarText}
                    numberOfLines={1}
                    ellipsizeMode="tail"
                  >
                    {preview}
                  </Text>
                </TouchableOpacity>
                <TouchableOpacity
                  style={styles.topMessageBarClose}
                  onPress={async () => {
                    try {
                      if (isOwner || isManager) {
                        const res = await groupApi.removeTopMessage(targetId);
                        if (res.code === 200) {
                          setGroupTopMessageId(null);
                          setGroupTopMessage(null);
                        }
                      } else {
                        const res = await groupApi.hideTopMessage(targetId);
                        if (res.code === 200) {
                          setGroupTopMessageId(null);
                          setGroupTopMessage(null);
                        }
                      }
                    } catch (_) {}
                  }}
                >
                  <Text style={styles.topMessageBarCloseText}>×</Text>
                </TouchableOpacity>
              </View>
            );
          })()
        : null}
      <View style={styles.chatListWrap}>
      <FlatList
        ref={listRef}
        style={{ flex: 1 }}
        data={invertedMessages}
        inverted
        keyExtractor={(item, index) =>
          `${item.tmpId ?? item.id ?? index}_${item.sendTime}_${index}`
        }
        renderItem={renderItem}
        contentContainerStyle={[
          styles.listContent,
          messages.length === 0 && styles.listContentEmpty,
        ]}
        onScroll={onScroll}
        onViewableItemsChanged={onViewableItemsChangedRef.current}
        viewabilityConfig={viewabilityConfigRef.current}
        scrollEventThrottle={100}
        onContentSizeChange={() => {
          const pendingId = pendingScrollToMessageIdRef.current;
          if (pendingId == null) return;
          requestAnimationFrame(() => {
            requestAnimationFrame(() => safeScrollToMessage(pendingId));
          });
        }}
        onEndReached={() => {
          if (hasMore && !messagesLoading) loadMore();
        }}
        onEndReachedThreshold={0.2}
        ListFooterComponent={
          messagesLoading ? (
            <ActivityIndicator size="small" style={{ padding: 8 }} />
          ) : null
        }
        onScrollToIndexFailed={info => {
          const pendingId = pendingScrollToMessageIdRef.current;
          if (pendingId != null) {
            setTimeout(() => safeScrollToMessage(pendingId), 150);
            return;
          }
          const idx = Math.max(
            0,
            Math.min(info.index, invertedMessages.length - 1),
          );
          if (invertedMessages.length > 0 && idx < invertedMessages.length) {
            try {
              listRef.current?.scrollToIndex({ index: idx, animated: true });
            } catch (_) {}
          }
        }}
        ListEmptyComponent={
          <Text style={styles.empty}>
            {searchKeyword.trim()
              ? t('chat.box.noMatchMessage')
              : t('chat.box.noMessage')}
          </Text>
        }
      />
      {!multiSelectMode && (showEmojiPicker || showToolsPanel) ? (
        <Pressable
          style={StyleSheet.absoluteFillObject}
          onPress={() => {
            setShowEmojiPicker(false);
            setShowToolsPanel(false);
          }}
        />
      ) : null}
      {!isAtBottom && messages.length > 0 && !multiSelectMode ? (
        <TouchableOpacity
          style={[styles.scrollToBottomBtn, { bottom: 80 + insets.bottom }]}
          onPress={() => scrollToBottom(true)}
          activeOpacity={0.8}
        >
          <IconFontFallback name="down" size={28} color={colors.primary} />
        </TouchableOpacity>
      ) : null}
      </View>
      {multiSelectMode && type !== 'SYSTEM' ? (
        <View
          style={[
            styles.multiSelectBottomBar,
            { paddingBottom: Math.max(insets.bottom, 8) },
          ]}
        >
          <TouchableOpacity
            style={styles.multiSelectBottomBtn}
            onPress={forwardSelectedMessages}
            activeOpacity={0.7}
          >
            <IconFont name="forward" size={22} color={colors.primary} />
            <Text style={styles.multiSelectBottomBtnLabel}>
              {t('chat.box.multiSelectForward')}
            </Text>
          </TouchableOpacity>
          <TouchableOpacity
            style={styles.multiSelectBottomBtn}
            onPress={mergeForwardSelectedMessages}
            activeOpacity={0.7}
          >
            <IconFont name="mergeBatch" size={22} color={colors.primary} />
            <Text style={styles.multiSelectBottomBtnLabel}>
              {t('chat.box.multiSelectMerge')}
            </Text>
          </TouchableOpacity>
          <TouchableOpacity
            style={styles.multiSelectBottomBtn}
            onPress={deleteSelectedMessages}
            activeOpacity={0.7}
          >
            <IconFont name="delete" size={22} color={colors.auth.error} />
            <Text
              style={[
                styles.multiSelectBottomBtnLabel,
                { color: colors.auth.error },
              ]}
            >
              {t([
                'chat.box.multiSelectDelete',
                'chat.box.MultiSelectDelete',
              ])}
            </Text>
          </TouchableOpacity>
        </View>
      ) : (
        <>
      {quoteMessage ? (
        <View style={styles.quoteBar}>
          <View style={styles.quoteBarContent}>
            <View style={styles.quoteBarIndicator} />
            <Text style={styles.quoteBarText} numberOfLines={1}>
              {getQuotePreviewText(quoteMessage, t)}
            </Text>
          </View>
          <TouchableOpacity onPress={() => setQuoteMessage(null)}>
            <Text style={styles.quoteClose}>×</Text>
          </TouchableOpacity>
        </View>
      ) : null}
      {type === 'GROUP' && atUserIds.length > 0 ? (
        <View style={styles.atBar}>
          <Text style={styles.atLabel}>@ </Text>
          <Text style={styles.atNames}>
            {atUserIds.includes(AT_ALL_ID) ? t('chat.box.atAllPrefix') : ''}
            {groupMembers
              .filter(m => atUserIds.includes(m.userId))
              .map(m => m.nickName)
              .join(' ')}
          </Text>
          <TouchableOpacity onPress={() => setAtUserIds([])}>
            <Text style={styles.quoteClose}>×</Text>
          </TouchableOpacity>
        </View>
      ) : null}
      <View
        style={[styles.inputRow, { paddingBottom: Math.max(insets.bottom, 4) }]}
      >
        {/* 1. 语音/键盘切换 - 对照 Android InputBar：语音模式时显示键盘图标返回文本输入 */}
        <TouchableOpacity
          style={styles.iconBtn}
          onPress={() => {
            Keyboard.dismiss();
            setShowEmojiPicker(false);
            setShowToolsPanel(false);
            if (isVoiceMode) {
              setIsVoiceMode(false);
            } else {
              setIsVoiceMode(true);
            }
          }}
        >
          <IconFontFallback
            name={isVoiceMode ? 'keyboard' : 'microphone'}
            size={22}
            color={colors.textSecondary}
          />
        </TouchableOpacity>
        {/* 2. 语音模式：长按说话 | 文本模式：输入框 */}
        {isVoiceMode ? (
          <HoldToTalkView
            onSend={result => onVoiceRecordSend(result)}
            style={styles.holdToTalk}
          />
        ) : (
          <>
            <ThemedTextInput
              style={styles.input}
              value={input}
              onChangeText={t => setInput(transformEmoji(t))}
              placeholder={
                isReceipt
                  ? t('chat.box.receiptPlaceholder').trim()
                  : t('chat.box.inputPlaceholder')
              }
              multiline
              maxLength={5000}
              onFocus={() => {
                setShowEmojiPicker(false);
                setShowToolsPanel(false);
              }}
            />
            {type === 'GROUP' ? (
              <TouchableOpacity
                style={styles.iconBtn}
                onPress={() => {
                  Keyboard.dismiss();
                  setAtModalVisible(true);
                }}
              >
                <IconFontFallback
                  name="at"
                  size={20}
                  color={colors.textSecondary}
                />
              </TouchableOpacity>
            ) : null}
            {/* 3. 表情按钮 */}
            <TouchableOpacity
              style={styles.iconBtn}
              onPress={() => {
                Keyboard.dismiss();
                setShowToolsPanel(false);
                setShowEmojiPicker(v => !v);
              }}
            >
              <IconFontFallback
                name={showEmojiPicker ? 'keyboard' : 'emoji'}
                size={22}
                color={showEmojiPicker ? colors.primary : colors.textSecondary}
              />
            </TouchableOpacity>
            {/* 4. 扩展面板 + */}
            <TouchableOpacity
              style={styles.iconBtn}
              onPress={() => {
                Keyboard.dismiss();
                setShowEmojiPicker(false);
                setShowToolsPanel(v => !v);
              }}
            >
              <IconFontFallback
                name="add"
                size={24}
                color={showToolsPanel ? colors.primary : colors.textSecondary}
              />
            </TouchableOpacity>
            {input.trim() || atUserIds.length > 0 ? (
              <TouchableOpacity style={styles.sendBtn} onPress={sendText}>
                <Text style={styles.sendBtnText}>{t('chat.box.send')}</Text>
              </TouchableOpacity>
            ) : null}
          </>
        )}
        {isVoiceMode ? (
          <>
            {type === 'GROUP' ? (
              <TouchableOpacity
                style={styles.iconBtn}
                onPress={() => {
                  Keyboard.dismiss();
                  setAtModalVisible(true);
                }}
              >
                <IconFontFallback
                  name="at"
                  size={20}
                  color={colors.textSecondary}
                />
              </TouchableOpacity>
            ) : null}
            <TouchableOpacity
              style={styles.iconBtn}
              onPress={() => {
                Keyboard.dismiss();
                setShowToolsPanel(false);
                setShowEmojiPicker(v => !v);
              }}
            >
              <IconFontFallback
                name="emoji"
                size={22}
                color={colors.textSecondary}
              />
            </TouchableOpacity>
            <TouchableOpacity
              style={styles.iconBtn}
              onPress={() => {
                Keyboard.dismiss();
                setShowEmojiPicker(false);
                setShowToolsPanel(v => !v);
              }}
            >
              <IconFontFallback
                name="add"
                size={24}
                color={showToolsPanel ? colors.primary : colors.textSecondary}
              />
            </TouchableOpacity>
          </>
        ) : null}
      </View>
      {showEmojiPicker ? (
        <EmojiPickerPanel
          panelHeight={240}
          onInsertEmojiCode={insertEmojiCode}
          onDeleteLastInInput={deleteLastCharInInput}
          onSendSticker={sendStickerMessage}
        />
      ) : null}
      {showToolsPanel && type !== 'SYSTEM' ? (
        <InlineToolsPanel
          chatType={type}
          isReceipt={isReceipt}
          onFile={() => {
            setShowToolsPanel(false);
            void sendFile();
          }}
          onAlbum={() => {
            setShowToolsPanel(false);
            void sendImage();
          }}
          onVideo={() => {
            setShowToolsPanel(false);
            void sendVideo();
          }}
          onCamera={() => {
            setShowToolsPanel(false);
            sendImageFromCamera();
          }}
          onLocation={() => {
            setShowToolsPanel(false);
            showAppStoreExperience();
          }}
          onVoiceMessage={() => {
            setShowToolsPanel(false);
            setVoiceRecordVisible(true);
          }}
          onVoiceCall={
            callsEnabled && type === 'PRIVATE'
              ? () => {
                  setShowToolsPanel(false);
                  showAppStoreExperience();
                }
              : undefined
          }
          onVideoCall={
            callsEnabled
              ? () => {
                  setShowToolsPanel(false);
                  showAppStoreExperience();
                }
              : undefined
          }
          onReceipt={
            type === 'GROUP'
              ? () => {
                  setIsReceipt(v => !v);
                  setShowToolsPanel(false);
                }
              : undefined
          }
        />
      ) : null}
        </>
      )}
      <BaseMemberSelectorModal
        visible={atModalVisible}
        title={t('component.at.title')}
        mode="AT"
        items={[
          ...(groupOwnerId != null && user?.id === groupOwnerId
            ? [
                {
                  id: AT_ALL_ID,
                  displayName: t('component.at.all'),
                  avatarUrl: null,
                } satisfies MemberSelectorItem,
              ]
            : []),
          ...groupMembers.map(
            (member): MemberSelectorItem => ({
              id: member.userId,
              displayName: member.nickName ?? '',
              avatarUrl: member.headImage ?? null,
            }),
          ),
        ]}
        initialSelected={atUserIds}
        multiple
        showSearch
        showSelectedPreview
        atAllId={AT_ALL_ID}
        searchPlaceholder={t('common.search')}
        onConfirm={ids => {
          setAtUserIds(ids);
          setAtModalVisible(false);
          Keyboard.dismiss();
        }}
        onClose={() => setAtModalVisible(false)}
      />
      <VoiceRecordModal
        visible={voiceRecordVisible}
        onSend={onVoiceRecordSend}
        onCancel={() => setVoiceRecordVisible(false)}
      />
      <ActionSheet
        visible={quoteSheetVisible}
        title={t('chat.box.operation')}
        options={
          quoteSheetItem?.quoteMessage?.id &&
          quoteSheetItem.quoteMessage.status !== MESSAGE_STATUS.RECALL
            ? [
                {
                  label: t('chat.box.locateToOriginal'),
                  onPress: () => {
                    setQuoteSheetVisible(false);
                    const id = quoteSheetItem.quoteMessage!.id;
                    if (id) {
                      setHighlightedMessageId(id);
                      safeScrollToMessage(id);
                      setTimeout(() => setHighlightedMessageId(null), 2500);
                    }
                    setQuoteSheetItem(null);
                  },
                },
              ]
            : []
        }
        onCancel={() => {
          setQuoteSheetVisible(false);
          setQuoteSheetItem(null);
        }}
        cancelLabel={t('common.cancel')}
      />
      {operationSheetVisible && operationAnchor && (
        <MessageContextMenu
          anchor={operationAnchor}
          options={operationSheetOptions}
          onClose={() => setOperationSheetVisible(false)}
        />
      )}
      <Modal visible={!!previewImageUrl} transparent animationType="fade">
        <Pressable
          style={styles.imagePreviewOverlay}
          onPress={() => setPreviewImageUrl(null)}
        >
          {previewImageUrl ? (
            <Image
              source={{ uri: previewImageUrl }}
              style={styles.imagePreviewImg}
              resizeMode="contain"
            />
          ) : null}
        </Pressable>
      </Modal>
      <VideoPreviewModal
        visible={!!previewVideoUrl}
        uri={previewVideoUrl}
        onClose={() => setPreviewVideoUrl(null)}
      />
    </KeyboardAvoidingView>
  );
}

  const { t } = useTranslation();

  const tools: { icon: string; label: string; onPress: () => void; active?: boolean }[] = [
    { icon: 'folder', label: t('chat.box.tools.file'), onPress: onFile },
    { icon: 'picture', label: t('chat.box.tools.album'), onPress: onAlbum },
    { icon: 'camera', label: t('chat.box.tools.camera'), onPress: onCamera },
    { icon: 'film', label: t('chat.box.tools.video'), onPress: onVideo },
    {
      icon: 'microphone',
      label: t('chat.box.tools.voiceMessage'),
      onPress: onVoiceMessage,
    },
  ];
  if (onLocation) {
    tools.push({
      icon: 'location',
      label: t('chat.box.tools.location'),
      onPress: onLocation,
    });
  }
  if (onVoiceCall) {
    tools.push({
      icon: 'call',
      label: t('chat.box.tools.voiceCall'),
      onPress: onVoiceCall,
    });
  }
  if (onVideoCall) {
    const isGroupChat = chatType === 'GROUP';
    tools.push({
      icon: 'video',
      label: isGroupChat
        ? t('chat.box.tools.groupCall')
        : t('chat.box.tools.videoCall'),
      onPress: onVideoCall,
    });
  }
  if (chatType === 'GROUP' && onReceipt) {
    tools.push({
      icon: 'receipt',
      label: isReceipt
        ? t('chat.box.closeReceipt')
        : t('chat.box.tools.receipt'),
      onPress: onReceipt,
      active: isReceipt,
    });
  }
  return (
    <View style={panelStyles.toolsPanel}>
      <View style={panelStyles.toolsGrid}>
        {tools.map(tool => (
          <TouchableOpacity
            key={`${tool.icon}-${tool.label}`}
            style={panelStyles.toolItem}
            activeOpacity={0.7}
            onPress={tool.onPress}
          >
            <View style={panelStyles.toolIconWrap}>
              <IconFontFallback
                name={tool.icon as any}
                size={24}
                color={tool.active ? colors.primary : colors.text}
              />
            </View>
            <Text style={panelStyles.toolLabel} numberOfLines={2}>
              {tool.label}
            </Text>
          </TouchableOpacity>
        ))}
      </View>
    </View>
  );
}

const panelStyles = StyleSheet.create({
  toolsPanel: {
    backgroundColor: colors.border,
    paddingHorizontal: 20,
    paddingVertical: 16,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.border,
  },
  toolsGrid: { flexDirection: 'row', flexWrap: 'wrap' },
  toolItem: { width: '25%', alignItems: 'center', marginBottom: 16 },
  toolIconWrap: {
    width: 54,
    height: 54,
    borderRadius: 12,
    backgroundColor: colors.card,
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 6,
  },
  toolIcon: { fontSize: 26 },
  toolLabel: {
    fontSize: 11,
    color: colors.textSecondary,
    textAlign: 'center',
    lineHeight: 14,
    minHeight: 32,
    marginTop: 2,
  },
});

function formatTime(ts: number): string {
  const d = new Date(ts);
  const now = new Date();
  const sameDay =
    d.getDate() === now.getDate() &&
    d.getMonth() === now.getMonth() &&
    d.getFullYear() === now.getFullYear();
  if (sameDay) {
    return `${d.getHours().toString().padStart(2, '0')}:${d
      .getMinutes()
      .toString()
      .padStart(2, '0')}`;
  }
  return `${d.getMonth() + 1}/${d.getDate()} ${d
    .getHours()
    .toString()
    .padStart(2, '0')}:${d.getMinutes().toString().padStart(2, '0')}`;
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  chatListWrap: { flex: 1, minHeight: 0 },
  headerBtnText: { fontSize: 15, color: colors.primary },
  headerTitle: { fontSize: 17, fontWeight: '600', color: colors.text },
  searchBar: {
    paddingHorizontal: 16,
    paddingVertical: 8,
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  searchInput: {
    height: 36,
    paddingHorizontal: 16,
    paddingVertical: 0,
    backgroundColor: colors.background,
    borderRadius: 18,
    fontSize: 15,
    color: colors.text,
  },
  topMessageBar: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: '#DEEEFD',
    paddingHorizontal: 12,
    paddingVertical: 10,
    marginHorizontal: 12,
    marginTop: 8,
    borderRadius: 10,
  },
  topMessageBarContent: { flex: 1, marginLeft: 8, minWidth: 0 },
  topMessageBarText: {
    fontSize: 14,
    color: colors.textSecondary,
    lineHeight: 20,
  },
  topMessageBarClose: {
    marginLeft: 8,
    padding: 4,
    minWidth: 28,
    alignItems: 'center',
  },
  topMessageBarCloseText: {
    fontSize: 20,
    color: colors.textSecondary,
    lineHeight: 24,
  },
  listContent: {
    padding: 12,
    paddingBottom: 24,
    flexGrow: 1,
    justifyContent: 'flex-end',
  },
  listContentEmpty: { flexGrow: 1 },
  empty: { textAlign: 'center', color: colors.textSecondary, padding: 24 },
  tipRow: { alignItems: 'center', marginVertical: 8 },
  tipText: { fontSize: 12, color: colors.textSecondary },
  messageCell: { marginVertical: 2 },
  /** 间隔 ≥5min 时居中一条时间，灰底圆角
messageTimePillWrap: { */    alignSelf: 'center',
    marginTop: 6,
    marginBottom: 4,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 10,
    backgroundColor: colors.border,
  },
  messageTimePillText: {
    fontSize: 11,
    color: colors.textSecondary,
  },
  messageRowWithCheckbox: {
    flexDirection: 'row',
    alignItems: 'flex-start',
  },
  /** 多选勾选列尽量窄，避免挤压气泡
multiSelectCheckboxHit: { */    width: 22,
    paddingTop: 10,
    justifyContent: 'flex-start',
    alignItems: 'center',
  },
  multiSelectCheckboxSpacer: { width: 22 },
  bubbleRow: {
    flexDirection: 'row',
    marginVertical: 4,
    alignItems: 'flex-start',
  },
  /** 与多选勾选列并存时占满剩余宽度，否则 justifyContent:flex-end 无法把气泡顶到右侧
bubbleRowFill: { flex: 1, minWidth: 0 } */  bubbleSelf: { justifyContent: 'flex-end' },
  bubbleOther: { justifyContent: 'flex-start' },
  bubbleHighlight: {
    backgroundColor: 'rgba(74,144,217,0.15)',
    borderRadius: 8,
  },
  /** 多选底栏 */ multiSelectBottomBar: { */    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'stretch',
    paddingHorizontal: 16,
    paddingVertical: 10,
    backgroundColor: colors.card,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.border,
  },
  multiSelectBottomBtn: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 4,
  },
  multiSelectBottomBtnLabel: {
    marginTop: 4,
    fontSize: 11,
    color: colors.primary,
    textAlign: 'center',
  },
  msgAvatar: {
    width: 36,
    height: 36,
    borderRadius: 8,
    backgroundColor: colors.primary,
    justifyContent: 'center',
    alignItems: 'center',
    marginHorizontal: 6,
  },
  senderName: {
    fontSize: 12,
    color: colors.textSecondary,
    marginBottom: 2,
    marginLeft: 4,
  },
  /** 引用块，统一灰底 #eee
quoteBlock: { */    backgroundColor: '#EEEEEE',
    paddingHorizontal: 6,
    paddingVertical: 4,
    borderRadius: 8,
    marginBottom: 0,
    maxWidth: 260,
  },
  quoteBodyDivider: {
    height: 1,
    backgroundColor: 'rgba(0,0,0,0.06)',
    marginHorizontal: 4,
    marginBottom: 8,
  },
  quoteBodyDividerSelf: {
    backgroundColor: 'rgba(255,255,255,0.25)',
  },
  quoteSenderName: {
    fontSize: 12,
    fontWeight: '700',
    color: '#666666',
    marginBottom: 2,
  },
  quoteText: { fontSize: 13, color: '#666666' },
  quoteTextSelf: {},
  quoteTextOther: {},
  receiptRow: { marginTop: 2, marginLeft: 4 },
  /** 私聊自己：已读/未读贴在气泡右侧下方
receiptRowPrivateSelf: { */    marginTop: 2,
    alignSelf: 'flex-end',
    marginRight: 4,
  },
  /** 与列表背景区分，避免与灰底/选中态融在一起
receiptText: { fontSize: 12, color: colors.text, fontWeight: '500' } */  bubbleContentWrap: {
    maxWidth: Math.min(Dimensions.get('window').width * 0.72, 280),
  },
  bubbleContentWrapSelf: { alignSelf: 'flex-end' },
  bubbleContentWrapOther: { alignSelf: 'flex-start' },
  bubble: { paddingHorizontal: 10, paddingVertical: 6, borderRadius: 12 },
  bubbleMedia: { padding: 2, borderRadius: 8 },
  bubbleSelfBg: { backgroundColor: colors.primary },
  bubbleOtherBg: { backgroundColor: colors.border },
  cardOuter: {
    paddingHorizontal: 0,
    paddingVertical: 0,
    borderRadius: 0,
    backgroundColor: 'transparent',
  },
  bubbleImage: { width: 180, height: 180, borderRadius: 6 },
  fileBubble: { minWidth: 200 },
  fileRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    paddingVertical: 6,
    paddingHorizontal: 4,
  },
  fileInfo: { flex: 1, minWidth: 0 },
  fileName: { fontSize: 15, fontWeight: '500' },
  fileSize: { fontSize: 12, marginTop: 2, opacity: 0.85 },
  fileTapHint: { fontSize: 11, marginTop: 4, opacity: 0.8 },
  videoWrap: {
    width: 180,
    height: 180,
    overflow: 'hidden',
    position: 'relative',
  },
  videoCover: { width: 180, height: 180 },
  videoPlaceholder: {
    backgroundColor: colors.border,
    justifyContent: 'center',
    alignItems: 'center',
  },
  videoPlayIcon: {
    position: 'absolute',
    top: '50%',
    left: '50%',
    marginTop: -24,
    marginLeft: -24,
    width: 48,
    height: 48,
    borderRadius: 24,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'center',
    alignItems: 'center',
  },
  videoPlayText: { color: colors.card, fontSize: 20 },
  videoDuration: {
    position: 'absolute',
    right: 8,
    bottom: 8,
    backgroundColor: 'rgba(0,0,0,0.6)',
    paddingHorizontal: 6,
    paddingVertical: 2,
    borderRadius: 4,
  },
  videoDurationText: { color: colors.card, fontSize: 11 },
  imagePreviewOverlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.9)',
    justifyContent: 'center',
    alignItems: 'center',
  },
  imagePreviewImg: {
    width: Dimensions.get('window').width,
    height: Dimensions.get('window').height,
  },
  videoPreviewOverlay: {
    flex: 1,
    backgroundColor: '#000',
    justifyContent: 'flex-start',
  },
  videoTopBar: {
    position: 'absolute',
    top: 0,
    left: 0,
    right: 0,
    height: 56,
    paddingHorizontal: 12,
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: 'rgba(0,0,0,0.45)',
    zIndex: 2,
  },
  videoTopBarBtn: {
    width: 32,
    height: 32,
    borderRadius: 16,
    alignItems: 'center',
    justifyContent: 'center',
  },
  videoTopBarTitle: {
    flex: 1,
    color: colors.card,
    textAlign: 'center',
    fontSize: 15,
    fontWeight: '600',
    paddingHorizontal: 12,
  },
  videoPlayerCard: {
    ...StyleSheet.absoluteFillObject,
    backgroundColor: '#000',
  },
  videoPlayer: {
    width: '100%',
    height: '100%',
  },
  videoLoadingMask: {
    ...StyleSheet.absoluteFillObject,
    justifyContent: 'center',
    alignItems: 'center',
    backgroundColor: 'rgba(0,0,0,0.25)',
  },
  videoErrorMask: {
    ...StyleSheet.absoluteFillObject,
    justifyContent: 'center',
    alignItems: 'center',
    backgroundColor: 'rgba(0,0,0,0.55)',
    gap: 14,
  },
  videoErrorText: {
    color: colors.card,
    fontSize: 14,
  },
  videoRetryBtn: {
    backgroundColor: colors.primary,
    borderRadius: 18,
    paddingHorizontal: 14,
    paddingVertical: 8,
  },
  videoRetryText: {
    color: colors.card,
    fontSize: 13,
    fontWeight: '600',
  },
  audioRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    borderRadius: 8,
    paddingHorizontal: 6,
    paddingVertical: 0,
  },
  audioPlayBtn: { padding: 2 },
  audioPlayIcon: { fontSize: 18, color: colors.primary },
  audioPlayIconSelf: { color: colors.card },
  audioDuration: { fontSize: 14, lineHeight: 18 },
  bubbleText: { fontSize: 16 },
  rtcMessageRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingVertical: 2,
  },
  rtcMessageText: { fontSize: 16 },
  bubbleTextSelf: { color: colors.card },
  bubbleTextOther: { color: colors.text },
  textExpandLink: {
    fontSize: 12,
    marginTop: 4,
    color: colors.primary,
  },
  mergeForwardBubble: {
    width: '100%',
    minWidth: 200,
    maxWidth: 260,
    paddingVertical: 10,
    paddingHorizontal: 12,
    backgroundColor: colors.card,
    borderRadius: 8,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
  },
  mergeForwardTitle: {
    fontSize: 15,
    fontWeight: '500',
    color: colors.text,
  },
  mergeForwardCountLine: {
    fontSize: 12,
    marginTop: 6,
    color: colors.textSecondary,
  },
  cardBubble: {
    width: 150,
    paddingVertical: 6,
    paddingHorizontal: 10,
    backgroundColor: colors.card,
  },
  cardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  cardAvatar: {
    marginRight: 10,
  },
  cardMeta: {
    flex: 1,
    minWidth: 0,
  },
  cardTitle: {
    fontSize: 16,
    fontWeight: '500',
  },
  cardSubtitle: {
    fontSize: 12,
    color: colors.textSecondary,
  },
  cardDivider: {
    height: StyleSheet.hairlineWidth,
    backgroundColor: colors.border,
    marginVertical: 6,
  },
  cardFooter: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 8,
  },
  cardExpired: {
    fontSize: 11,
    color: colors.error,
  },
  failedHint: { fontSize: 12, color: colors.error, marginTop: 4 },
  bubbleBodyWrap: { position: 'relative' },
  uploadOverlay: {
    position: 'absolute',
    left: 0,
    right: 0,
    top: 0,
    bottom: 0,
    backgroundColor: 'rgba(0,0,0,0.5)',
    borderRadius: 8,
    justifyContent: 'center',
    alignItems: 'center',
    gap: 10,
  },
  uploadProgressTrack: {
    position: 'absolute',
    left: 8,
    right: 8,
    bottom: 8,
    height: 4,
    backgroundColor: 'rgba(255,255,255,0.3)',
    borderRadius: 2,
    overflow: 'hidden',
  },
  uploadProgressBar: {
    height: 4,
    backgroundColor: colors.primary,
    borderRadius: 2,
  },
  scrollToBottomBtn: {
    position: 'absolute',
    right: 16,
    bottom: 80,
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: colors.card,
    justifyContent: 'center',
    alignItems: 'center',
    shadowColor: colors.text,
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.2,
    shadowRadius: 4,
    elevation: 4,
  },
  /** 引用条，显示可读预览
quoteBar: { */    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 8,
    backgroundColor: colors.border,
    borderTopWidth: 1,
    borderTopColor: colors.border,
  },
  quoteBarContent: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    paddingRight: 8,
    maxWidth: 260,
  },
  quoteBarIndicator: {
    width: 2,
    height: 16,
    backgroundColor: colors.primary,
    marginRight: 8,
  },
  quoteBarText: { flex: 1, fontSize: 14, color: colors.textSecondary },
  quoteClose: {
    fontSize: 20,
    color: colors.textSecondary,
    paddingHorizontal: 8,
  },
  atBar: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 6,
    backgroundColor: colors.border,
    borderTopWidth: 1,
    borderTopColor: colors.border,
  },
  atLabel: { fontSize: 14, color: colors.primary, marginRight: 4 },
  atNames: { flex: 1, fontSize: 14, color: colors.text },
  inputRow: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    paddingVertical: 4,
    paddingHorizontal: 6,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.border,
    backgroundColor: colors.card,
  },
  iconBtn: {
    justifyContent: 'center',
    paddingHorizontal: 8,
    paddingVertical: 6,
  },
  holdToTalk: { flex: 1 },
  input: {
    flex: 1,
    height: 36,
    minHeight: 36,
    maxHeight: 52,
    paddingHorizontal: 10,
    paddingVertical: 2,
    backgroundColor: colors.border,
    borderRadius: 16,
    fontSize: 16,
  },
  sendBtn: {
    marginLeft: 6,
    paddingHorizontal: 14,
    paddingVertical: 8,
    justifyContent: 'center',
    backgroundColor: colors.primary,
    borderRadius: 18,
  },
  sendBtnText: { color: colors.card, fontSize: 15 },
});
