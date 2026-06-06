function formatTime(
  ts: number | null | undefined,
  yesterdayLabel: string,
): string {
  if (!ts) return '';
  const d = new Date(ts);
  const now = new Date();
  const sameDay =
    d.getDate() === now.getDate() &&
    d.getMonth() === now.getMonth() &&
    d.getFullYear() === now.getFullYear();
  if (sameDay)
    return `${d.getHours().toString().padStart(2, '0')}:${d
      .getMinutes()
      .toString()
      .padStart(2, '0')}`;
  const yesterday = new Date(now);
  yesterday.setDate(yesterday.getDate() - 1);
  if (
    d.getDate() === yesterday.getDate() &&
    d.getMonth() === yesterday.getMonth() &&
    d.getFullYear() === yesterday.getFullYear()
  )
    return yesterdayLabel;
  return `${d.getMonth() + 1}/${d.getDate()}`;
}

export function ChatListScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const tabNav = useNavigation<TabNav>();
  const dispatch = useAppDispatch();
  const userId = useAppSelector(s => s.auth.user?.id);
  const chats = useAppSelector(selectChats);
  const friends = useAppSelector(s => s.friend?.friends ?? []);
  const getPrivateDisplayName = (targetId: number) => {
    const f = friends.find(x => x.id === targetId && !x.deleted);
    return f ? f.remarkNickName || f.nickName : null;
  };
  const getPrivateAvatar = (targetId: number): string | null => {
    const f = friends.find(x => x.id === targetId && !x.deleted);
    if (!f) return null;
    return f.headImageThumb ?? f.headImage ?? null;
  };
  const getChatAvatarUrl = (chat: Chat): string | null => {
    const raw =
      chat.type === 'PRIVATE'
        ? getPrivateAvatar(chat.targetId) ?? chat.headImage
        : chat.headImage;
    return raw ? resolveAvatarUrl(raw) : null;
  };
  const [showMenu, setShowMenu] = useState(false);
  const [showSearch, setShowSearch] = useState(false);
  const [searchText, setSearchText] = useState('');
  const [draftByChatId, setDraftByChatId] = useState<Record<string, string>>({});

  const refreshDrafts = useCallback(() => {
    if (!userId) {
      setDraftByChatId({});
      return;
    }
    chatDb.getAllDrafts(userId).then(setDraftByChatId).catch(() => {});
  }, [userId]);

  useEffect(() => {
    refreshDrafts();
  }, [refreshDrafts]);

  useFocusEffect(
    useCallback(() => {
      refreshDrafts();
    }, [refreshDrafts]),
  );

    const keyword = searchText.trim().toLowerCase();
    return sorted.filter(chat =>
      chat.showName?.toLowerCase().includes(keyword),
    );
  }, [chats, searchText]);

  const [searchResults, setSearchResults] = useState<MessageSearchResult[]>([]);
  const [isSearching, setIsSearching] = useState(false);
  const searchDebounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    if (!searchText.trim()) {
      setSearchResults([]);
      setIsSearching(false);
      return;
    }
    setIsSearching(true);
    searchDebounceRef.current && clearTimeout(searchDebounceRef.current);
    searchDebounceRef.current = setTimeout(() => {
      if (!userId) {
        setSearchResults([]);
        setIsSearching(false);
        searchDebounceRef.current = null;
        return;
      }
      searchMessagesGlobal(userId, chats, searchText.trim(), 100).then(res => {
        setSearchResults(res);
        setIsSearching(false);
      });
      searchDebounceRef.current = null;
    }, 300);
    return () => {
      searchDebounceRef.current && clearTimeout(searchDebounceRef.current);
    };
  }, [chats, searchText, userId]);

  const swipeRefs = useRef<Record<string, Swipeable | null>>({});
  const openSwipeId = useRef<string | null>(null);

  const goToAddFriend = () => {
    setShowMenu(false);
    tabNav.navigate('Friend', { screen: 'UserSearch' });
  };
  const goToCreateGroup = () => {
    setShowMenu(false);
    tabNav.navigate('Group', { screen: 'CreateGroup' });
  };
  const goToScan = () => {
    setShowMenu(false);
    navigation.navigate('Scan');
  };
  const goToFavoriteCenter = () => {
    setShowMenu(false);
    navigation.navigate('FavoriteCenter' as never);
  };

  const closeAllSwipeables = () => {
    if (openSwipeId.current) {
      swipeRefs.current[openSwipeId.current]?.close();
      openSwipeId.current = null;
    }
  };

  const closeSwipeable = (chatId: string) => {
    swipeRefs.current[chatId]?.close();
    if (openSwipeId.current === chatId) openSwipeId.current = null;
  };

  const onSwipeOpen = (chatId: string) => {
    if (openSwipeId.current && openSwipeId.current !== chatId) {
      swipeRefs.current[openSwipeId.current]?.close();
    }
    openSwipeId.current = chatId;
  };

  const toggleTop = async (item: {
    id: string;
    type: ChatType;
    targetId: number;
    isTop: boolean;
  }) => {
    const isPrivate = item.type === 'PRIVATE';
    try {
      if (isPrivate) await friendApi.setFriendTop(item.targetId, !item.isTop);
      else await groupApi.setGroupTop(item.targetId, !item.isTop);
      dispatch(
        updateChat({ chatId: item.id, changes: { isTop: !item.isTop } }),
      );
    } catch {
      Toast.show(t('common.operationFailed'), { type: 'error' });
    }
    closeSwipeable(item.id);
  };

  const toggleDnd = async (item: {
    id: string;
    type: ChatType;
    targetId: number;
    isDnd: boolean;
  }) => {
    const isPrivate = item.type === 'PRIVATE';
    try {
      if (isPrivate) await friendApi.setFriendDnd(item.targetId, !item.isDnd);
      else await groupApi.setGroupDnd(item.targetId, !item.isDnd);
      dispatch(
        updateChat({ chatId: item.id, changes: { isDnd: !item.isDnd } }),
      );
    } catch {
      Toast.show(t('common.operationFailed'), { type: 'error' });
    }
    closeSwipeable(item.id);
  };

  const doRemove = (item: { id: string }) => {
    dispatch(removeChat(item.id));
    if (userId) {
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
    closeSwipeable(item.id);
  };

  const renderRightActions = (item: {
    id: string;
    type: ChatType;
    targetId: number;
    isTop: boolean;
    isDnd: boolean;
  }) => {
    return (
      <View style={styles.swipeActions}>
        <TouchableOpacity
          style={[styles.swipeBtn, styles.swipeBtnTop]}
          onPress={() => toggleTop(item)}
          accessibilityRole="button"
          accessibilityLabel={
            item.isTop ? t('chat.list.cancelTop') : t('chat.list.top')
          }
        >
          <IconFont
            name={item.isTop ? 'arrowDown' : 'arrowUp'}
            size={24}
            color={colors.card}
          />
        </TouchableOpacity>
        <TouchableOpacity
          style={[styles.swipeBtn, styles.swipeBtnDnd]}
          onPress={() => toggleDnd(item)}
          accessibilityRole="button"
          accessibilityLabel={
            item.isDnd ? t('chat.list.cancelDnd') : t('chat.list.dnd')
          }
        >
          <IconFont
            name={item.isDnd ? 'notificationsOn' : 'notificationsOff'}
            size={24}
            color={colors.card}
          />
        </TouchableOpacity>
        <TouchableOpacity
          style={[styles.swipeBtn, styles.swipeBtnDel]}
          onPress={() => doRemove(item)}
          accessibilityRole="button"
          accessibilityLabel={t('chat.list.delete')}
        >
          <IconFont name="delete" size={24} color={colors.card} />
        </TouchableOpacity>
      </View>
    );
  };

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={0}
    >
      <View style={styles.headerBar}>
        <Text style={styles.headerTitle}>{t('chat.list.title')}</Text>
        <View style={styles.headerActions}>
          <TouchableOpacity
            style={styles.headerIconBtn}
            onPress={() => {
              setShowSearch(v => !v);
              if (showSearch) setSearchText('');
            }}
          >
            {showSearch ? (
              <Text style={styles.headerIconText}>×</Text>
            ) : (
              <IconFontFallback
                name="search-small"
                size={22}
                color={colors.text}
              />
            )}
          </TouchableOpacity>
          <TouchableOpacity
            style={styles.headerMenuBtn}
            onPress={() => setShowMenu(true)}
          >
            <Text style={styles.headerMenuIcon}>⋮</Text>
          </TouchableOpacity>
        </View>
      </View>
      {showSearch ? (
        <View style={styles.searchBar}>
          <ThemedTextInput
            variant="search"
            style={styles.searchInput}
            value={searchText}
            onChangeText={setSearchText}
            placeholder={t('chat.list.searchPlaceholder')}
            autoFocus
          />
        </View>
      ) : null}
      <Modal visible={showMenu} transparent animationType="fade">
        <Pressable
          style={styles.menuOverlay}
          onPress={() => setShowMenu(false)}
        >
          <View style={[styles.menuDropdown, { top: insets.top + 50 }]}>
            <TouchableOpacity style={styles.menuItem} onPress={goToAddFriend}>
              <Text style={styles.menuItemText}>
                {t('chat.list.addFriend')}
              </Text>
            </TouchableOpacity>
            <TouchableOpacity style={styles.menuItem} onPress={goToCreateGroup}>
              <Text style={styles.menuItemText}>
                {t('chat.list.createGroup')}
              </Text>
            </TouchableOpacity>
            <TouchableOpacity style={styles.menuItem} onPress={goToScan}>
              <Text style={styles.menuItemText}>{t('chat.list.scan')}</Text>
            </TouchableOpacity>
            <TouchableOpacity style={styles.menuItem} onPress={goToFavoriteCenter}>
              <Text style={styles.menuItemText}>
                {t('chat.list.favoriteCenter')}
              </Text>
            </TouchableOpacity>
          </View>
        </Pressable>
      </Modal>
      {searchText.trim() ? (
        isSearching ? (
          <View style={styles.emptyWrap}>
            <Text style={styles.emptyText}>{t('chat.list.searching')}</Text>
          </View>
        ) : filteredChats.length === 0 && searchResults.length === 0 ? (
          <View style={styles.emptyWrap}>
            <Text style={styles.emptyText}>
              {t('chat.list.noResult', { keyword: searchText })}
            </Text>
          </View>
        ) : (
          <SectionList<Chat | MessageSearchResult, SearchSection>
            sections={[
              ...(filteredChats.length > 0
                ? [
                    {
                      key: 'chats' as const,
                      data: filteredChats,
                      title: t('chat.list.chats'),
                    },
                  ]
                : []),
              ...(searchResults.length > 0
                ? [
                    {
                      key: 'messages' as const,
                      data: searchResults,
                      title: t('chat.list.messages'),
                    },
                  ]
                : []),
            ]}
            keyExtractor={item =>
              'chatId' in item
                ? `msg_${(item as unknown as MessageSearchResult).chatId}_${
                    (item as unknown as MessageSearchResult).latestMessage
                      .messageId
                  }`
                : `chat_${(item as unknown as Chat).id}`
            }
            renderSectionHeader={({ section }) => (
              <View style={styles.sectionHeader}>
                <Text style={styles.sectionTitle}>{section.title}</Text>
              </View>
            )}
            renderItem={({ item, section }) => {
              if (section.key === 'chats') {
                const chat = item as unknown as Chat;
                const avatarUrl = getChatAvatarUrl(chat);
                const privateFriend = friends.find(
                  x => x.id === chat.targetId && !x.deleted,
                );
                return (
                  <TouchableOpacity
                    activeOpacity={0.6}
                    style={[styles.item, chat.isTop && styles.itemTop]}
                    onPress={() => {
                      closeAllSwipeables();
                      if (chat.type === 'SYSTEM') {
                        navigation.navigate('SystemNotificationList');
                      } else {
                        navigation.navigate('ChatBox', {
                          chatId: chat.id,
                          type: chat.type,
                          targetId: chat.targetId,
                        });
                      }
                    }}
                  >
                    <View style={styles.itemRowWrap}>
                      {chat.isTop ? (
                        <View style={styles.pinIndicator} pointerEvents="none" />
                      ) : null}
                      <AvatarWithOnlineDot
                        size={48}
                        radius={8}
                        uri={avatarUrl}
                        name={
                          (chat.type === 'PRIVATE'
                            ? getPrivateDisplayName(chat.targetId)
                            : null) || chat.showName
                        }
                        iconName={chat.type === 'GROUP' ? 'tab-group' : undefined}
                        style={styles.avatarImg}
                        showOnline={chat.type === 'PRIVATE'}
                        online={privateFriend?.online ?? false}
                      />
                    <View style={styles.middle}>
                      <Text
                        style={styles.name}
                        numberOfLines={1}
                        ellipsizeMode="tail"
                      >
                        {chat.type === 'PRIVATE'
                          ? getPrivateDisplayName(chat.targetId) ||
                            chat.showName
                          : chat.showName}
                      </Text>
                      <Text style={styles.searchSubtitle}>
                        {t('chat.list.chatNameMatch')}
                      </Text>
                    </View>
                    </View>
                  </TouchableOpacity>
                );
              }
              const result = item as unknown as MessageSearchResult;
              const type = result.chatId.startsWith('PRIVATE_')
                ? 'PRIVATE'
                : result.chatId.startsWith('GROUP_')
                ? 'GROUP'
                : 'PRIVATE';
              return (
                <TouchableOpacity
                  activeOpacity={0.6}
                  style={styles.searchMsgItem}
                  onPress={() => {
                    closeAllSwipeables();
                    navigation.navigate('ChatBox', {
                      chatId: result.chatId,
                      type,
                      targetId: result.targetId,
                      targetMessageId: result.latestMessage.messageId,
                    });
                  }}
                >
                <AvatarWithOnlineDot
                  size={48}
                  radius={8}
                  uri={resolveAvatarUrl(result.headImage)}
                  name={result.showName}
                  iconName={type === 'GROUP' ? 'tab-group' : undefined}
                  style={styles.avatarImg}
                />
                  <View style={styles.middle}>
                    <Text
                      style={styles.name}
                      numberOfLines={1}
                      ellipsizeMode="tail"
                    >
                      {result.showName}
                    </Text>
                    <Text style={styles.searchPreview} numberOfLines={2}>
                      {result.latestMessage.content}
                    </Text>
                    <Text style={styles.searchMeta}>
                      {t('chat.list.matchCount', { count: result.matchCount })}
                    </Text>
                  </View>
                </TouchableOpacity>
              );
            }}
            stickySectionHeadersEnabled={false}
            keyboardShouldPersistTaps="handled"
          />
        )
      ) : (
        <FlatList
          data={filteredChats}
          keyExtractor={item => item.id}
          onScrollBeginDrag={closeAllSwipeables}
                        const f = friends.find(
                          x => x.id === item.targetId && !x.deleted,
                        );
                        return f?.online ?? false;
                      })()
                    }
                  />
                <View style={styles.middle}>
                  <View style={styles.nameRow}>
                    <Text
                      style={styles.name}
                      numberOfLines={1}
                      ellipsizeMode="tail"
                    >
                      {item.type === 'PRIVATE'
                        ? getPrivateDisplayName(item.targetId) || item.showName
                        : item.showName}
                    </Text>
                    <Text style={styles.time}>
                      {formatTime(item.lastSendTime, t('common.yesterday'))}
                    </Text>
                  </View>
                  <View style={styles.previewRow}>
                    <EmojiText
                      content={(() => {
                        const d = draftByChatId[item.id];
                        if (d != null && d.trim() !== '') {
                          const body =
                            d.length > 80 ? `${d.slice(0, 80)}…` : d;
                          return t('chat.list.draftPrefix') + body;
                        }
                        const atPrefix =
                          item.type === 'GROUP' && (item.atMe || item.atAll)
                            ? item.atAll
                              ? t('chat.list.atAllPrefix')
                              : t('chat.list.atMePrefix')
                            : '';
                        return atPrefix + (item.lastContent ?? '');
                      })()}
                      style={styles.preview}
                      numberOfLines={1}
                    />
                    {item.isDnd ? (
                      <IconFont
                        name="dnd"
                        size={14}
                        color={colors.placeholder}
                        style={styles.dndIcon}
                      />
                    ) : null}
                    {item.unreadCount > 0 ? (
                      <View style={styles.badge}>
                        <Text style={styles.badgeText}>
                          {item.unreadCount > 99 ? '99+' : item.unreadCount}
                        </Text>
                      </View>
                    ) : null}
                  </View>
                </View>
                </View>
              </TouchableOpacity>
            </Swipeable>
          )}
          ListEmptyComponent={
            <View style={styles.emptyWrap}>
              <Text style={styles.emptyText}>{t('chat.list.empty')}</Text>
              <Text style={styles.emptyHint}>{t('chat.list.emptyHint')}</Text>
            </View>
          }
        />
      )}
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  headerBar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    height: 44,
    paddingHorizontal: 12,
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  headerTitle: { fontSize: 18, fontWeight: '700', color: colors.text },
  headerActions: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  headerIconBtn: { padding: 8 },
  headerIconText: { fontSize: 24, color: colors.text, fontWeight: '300' },
  headerMenuBtn: { padding: 8 },
  headerMenuIcon: { fontSize: 22, color: colors.text, fontWeight: '600' },
  searchBar: {
    paddingHorizontal: 12,
    paddingVertical: 4,
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  searchInput: {
    height: 32,
    backgroundColor: colors.background,
    borderRadius: 14,
    paddingHorizontal: 12,
    paddingVertical: 0,
    fontSize: 15,
    color: colors.text,
  },
  menuOverlay: { flex: 1, backgroundColor: 'rgba(0,0,0,0.3)' },
  menuDropdown: {
    position: 'absolute',
    right: 12,
    minWidth: 140,
    backgroundColor: colors.card,
    borderRadius: 8,
    shadowColor: colors.text,
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.15,
    shadowRadius: 8,
    elevation: 4,
    overflow: 'hidden',
  },
  menuItem: { paddingVertical: 14, paddingHorizontal: 20 },
  menuItemText: { fontSize: 16, color: colors.text },
  item: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 12,
    backgroundColor: colors.card,
  },
  /** 置顶行背景 */ itemTop: { backgroundColor: colors.chatList.topRowBackground } */  itemRowWrap: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    position: 'relative',
  },
  /** 置顶角标：右上角小圆点 */ pinIndicator: { */    position: 'absolute',
    top: 2,
    right: 2,
    width: 6,
    height: 6,
    borderRadius: 3,
    backgroundColor: colors.primary,
    zIndex: 2,
  },
  avatarImg: { marginRight: 12 },
  middle: { flex: 1 },
  nameRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  name: {
    fontSize: 16,
    fontWeight: '500',
    color: colors.text,
    flex: 1,
    marginRight: 8,
  },
  time: { fontSize: 12, color: colors.textSecondary },
  previewRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginTop: 4,
  },
  preview: {
    fontSize: 14,
    color: colors.textSecondary,
    flex: 1,
    marginRight: 8,
    minWidth: 0,
  },
  /** 免打扰：预览行末尾图标 */ dndIcon: { marginLeft: 4, flexShrink: 0 } */  badge: {
    backgroundColor: colors.error,
    minWidth: 18,
    height: 18,
    borderRadius: 9,
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: 5,
  },
  badgeText: { color: colors.card, fontSize: 11, fontWeight: '600' },
  emptyWrap: { alignItems: 'center', paddingTop: 80 },
  emptyText: { fontSize: 16, color: colors.textSecondary },
  sectionHeader: {
    paddingHorizontal: 12,
    paddingVertical: 8,
    backgroundColor: colors.background,
  },
  sectionTitle: {
    fontSize: 13,
    color: colors.textSecondary,
    fontWeight: '500',
  },
  searchSubtitle: { fontSize: 12, color: colors.textSecondary, marginTop: 2 },
  searchPreview: { fontSize: 14, color: colors.textSecondary, marginTop: 2 },
  searchMeta: { fontSize: 12, color: colors.placeholder, marginTop: 2 },
  searchMsgItem: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 12,
    backgroundColor: colors.card,
  },
  emptyHint: { fontSize: 14, color: colors.textSecondary, marginTop: 8 },
  swipeActions: { flexDirection: 'row', alignItems: 'stretch' },
  swipeBtn: {
    justifyContent: 'center',
    alignItems: 'center',
    width: 56,
    paddingVertical: 8,
  },
  swipeBtnTop: { backgroundColor: '#EF975D' },
  swipeBtnDnd: { backgroundColor: '#9CA3AF' },
  swipeBtnDel: { backgroundColor: '#E5554F' },
});
