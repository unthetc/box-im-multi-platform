export function FriendListScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const dispatch = useAppDispatch();
  const user = useAppSelector(s => s.auth.user);
  const friends = useAppSelector(selectFriends);
  const requests = useAppSelector(selectRequests);
  const [showSearch, setShowSearch] = useState(false);
  const [searchText, setSearchText] = useState('');
  const listRef = useRef<FlatList<FriendRow> | null>(null);

  useFocusEffect(
    useCallback(() => {
      dispatch(loadFriends());
      dispatch(loadRequests());
    }, [dispatch]),
  );

  const pendingCount =
    user?.id != null ? requests.filter(r => r.recvId === user.id).length : 0;

  const activeFriends = useMemo(
    () => friends.filter(f => !f.deleted),
    [friends],
  );

  const filteredFriends = useMemo(() => {
    const k = searchText.trim().toLowerCase();
    if (!k) return activeFriends;
    return activeFriends.filter(f =>
      (f.remarkNickName || f.nickName || f.userName || '')
        .toLowerCase()
        .includes(k),
    );
  }, [activeFriends, searchText]);

  // 取首字母
  const getFirstLetter = (name: string): string => {
    const s = (name || '').trim();
    if (!s) return '#';
    const first = s.charAt(0);
    if (first >= 'a' && first <= 'z') return first.toUpperCase();
    if (first >= 'A' && first <= 'Z') return first;
    if (first >= '0' && first <= '9') return '#';
    try {
      const py = pinyin(first, { toneType: 'none', type: 'normal' });
      const letter = py && py[0] ? py[0].toUpperCase() : '';
      return /^[A-Z]$/.test(letter) ? letter : '#';
    } catch {
      return '#';
    }
  };

  // 分组 + 索引数据
  const { rows, indexLetters, indexPositions } = useMemo(() => {
    const withShowName = filteredFriends.map(f => ({
      ...f,
      showName: f.remarkNickName || f.nickName || f.userName || '',
    }));

    const groups: Record<string, Friend[]> = {};
    withShowName.forEach(f => {
      const letter = getFirstLetter(f.showName);
      if (!groups[letter]) groups[letter] = [];
      groups[letter].push(f);
    });

    const letters = Object.keys(groups).sort((a, b) => {
      if (a === '#') return 1;
      if (b === '#') return -1;
      return a.localeCompare(b);
    });

    const data: FriendRow[] = [];
    const positions: Record<string, number> = {};

    letters.forEach(letter => {
      positions[letter] = data.length;
      data.push({ key: `header-${letter}`, type: 'header', letter });
      groups[letter]
        .sort((a, b) => (a as any).showName.localeCompare((b as any).showName))
        .forEach(f => {
          data.push({ key: `friend-${f.id}`, type: 'friend', friend: f });
        });
    });

    return { rows: data, indexLetters: letters, indexPositions: positions };
  }, [filteredFriends]);

  const listHeader = (
    <>
      <TouchableOpacity
        activeOpacity={0.6}
        style={styles.newFriendRow}
        onPress={() => navigation.navigate('FriendRequestList')}
      >
        <View style={styles.newFriendIconWrap}>
          <IconFontFallback
            name="tab-friend"
            size={22}
            color={colors.primary}
          />
        </View>
        <Text style={styles.newFriendLabel}>{t('friend.list.newFriend')}</Text>
        {pendingCount > 0 ? (
          <View style={styles.badge}>
            <Text style={styles.badgeText}>
              {pendingCount > 99 ? '99+' : pendingCount}
            </Text>
          </View>
        ) : null}
      </TouchableOpacity>
      {filteredFriends.length === 0 ? null : (
        <View style={styles.sectionHeader}>
          <Text style={styles.sectionTitle}>{t('friend.list.title')}</Text>
        </View>
      )}
    </>
  );

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={0}
    >
      <View style={styles.headerBar}>
        <Text style={styles.headerTitle}>{t('friend.list.title')}</Text>
        <View style={styles.headerActions}>
          <TouchableOpacity
            style={styles.iconBtn}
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
            style={styles.iconBtn}
            onPress={() => navigation.navigate('UserSearch')}
          >
            <IconFontFallback name="add" size={22} color={colors.text} />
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
            placeholder={t('friend.list.searchPlaceholder')}
            autoFocus
          />
        </View>
      ) : null}
      <View style={{ flex: 1 }}>
        <FlatList
          ref={listRef}
          data={rows}
          keyExtractor={item => item.key}
          keyboardShouldPersistTaps="handled"
          ListHeaderComponent={listHeader}
          renderItem={({ item }) =>
            item.type === 'header' ? (
              <View style={styles.groupHeader}>
                <Text style={styles.groupHeaderText}>{item.letter}</Text>
              </View>
            ) : (
              <TouchableOpacity
                activeOpacity={0.6}
                style={styles.item}
                onPress={() =>
                  navigation.navigate('FriendDetail', {
                    friendId: item.friend.id,
                  })
                }
              >
                <AvatarWithOnlineDot
                  size={44}
                  radius={8}
                  uri={resolveAvatarUrl(item.friend.headImage)}
                  name={
                    item.friend.remarkNickName ||
                    item.friend.nickName ||
                    item.friend.userName
                  }
                  iconName="tab-mine"
                  style={styles.avatar}
                  showOnline
                  online={item.friend.online ?? false}
                />
                <View style={styles.itemContent}>
                  <Text
                    style={styles.name}
                    numberOfLines={1}
                    ellipsizeMode="tail"
                  >
                    {item.friend.remarkNickName ||
                      item.friend.nickName ||
                      item.friend.userName}
                  </Text>
                  {item.friend.signature ? (
                    <Text style={styles.signature} numberOfLines={1}>
                      {item.friend.signature}
                    </Text>
                  ) : null}
                </View>
              </TouchableOpacity>
            )
          }
          ListEmptyComponent={
            <View style={styles.emptyWrap}>
              <Text style={styles.emptyText}>{t('friend.list.empty')}</Text>
              <Text style={styles.emptyHint}>{t('friend.list.emptyHint')}</Text>
            </View>
          }
          onScrollToIndexFailed={info => {
            setTimeout(() => {
              listRef.current?.scrollToIndex({
                index: Math.min(info.index, rows.length - 1),
                animated: true,
              });
            }, 100);
          }}
        />

        {indexLetters.length > 0 && (
          <View style={styles.indexBar}>
            {indexLetters.map(letter => (
              <TouchableOpacity
                key={letter}
                style={styles.indexItem}
                activeOpacity={0.6}
                onPress={() => {
                  const pos = indexPositions[letter];
                  if (pos != null && rows.length > 0) {
                    listRef.current?.scrollToIndex({
                      index: pos,
                      animated: true,
                    });
                  }
                }}
              >
                <Text style={styles.indexText}>{letter}</Text>
              </TouchableOpacity>
            ))}
          </View>
        )}
      </View>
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
  headerActions: { flexDirection: 'row', alignItems: 'center', gap: 4 },
  iconBtn: { padding: 8 },
  headerIconText: { fontSize: 24, color: colors.text, fontWeight: '300' },
  searchBar: {
    paddingHorizontal: 12,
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
  newFriendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 12,
    backgroundColor: colors.card,
  },
  newFriendIconWrap: {
    width: 42,
    height: 42,
    borderRadius: 8,
    backgroundColor: colors.primary + '18',
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 10,
  },
  newFriendLabel: { flex: 1, fontSize: 16, color: colors.text },
  badge: {
    minWidth: 18,
    height: 18,
    borderRadius: 9,
    backgroundColor: colors.error,
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: 5,
  },
  badgeText: { fontSize: 11, color: colors.card, fontWeight: '600' },
  sectionHeader: {
    paddingHorizontal: 12,
    paddingVertical: 8,
    backgroundColor: colors.border,
  },
  sectionTitle: {
    fontSize: 13,
    color: colors.textSecondary,
    fontWeight: '500',
  },
  headerBtn: {
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderRadius: 16,
    backgroundColor: colors.border,
  },
  headerBtnPrimary: { backgroundColor: colors.primary },
  headerBtnText: { fontSize: 14, color: colors.text },
  headerBtnTextPrimary: { fontSize: 14, color: colors.card },
  item: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 12,
    backgroundColor: colors.card,
  },
  avatar: {
    marginRight: 12,
  },
  itemContent: { flex: 1 },
  name: { fontSize: 16, fontWeight: '500', color: colors.text },
  signature: { fontSize: 13, color: colors.textSecondary, marginTop: 2 },
  emptyWrap: { alignItems: 'center', paddingTop: 80 },
  emptyText: { fontSize: 16, color: colors.textSecondary },
  emptyHint: { fontSize: 14, color: colors.textSecondary, marginTop: 8 },
  groupHeader: {
    paddingHorizontal: 12,
    paddingVertical: 4,
    backgroundColor: colors.border,
  },
  groupHeaderText: {
    fontSize: 12,
    color: colors.textSecondary,
  },
  indexBar: {
    position: 'absolute',
    right: 4,
    top: 60,
    bottom: 40,
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: 2,
  },
  indexItem: {
    paddingVertical: 2,
    paddingHorizontal: 2,
  },
  indexText: {
    fontSize: 11,
    color: colors.textSecondary,
  },
});
