function resolveMemberCount(group: any, fallbackCount?: number | null): number | null {
  const candidates = [
    fallbackCount ?? null,
    group?.memberCount,
    group?.member_count,
    group?.memberNum,
    group?.groupMemberCount,
    group?.userCount,
    Array.isArray(group?.members)
      ? group.members.filter((m: any) => !m?.quit).length
      : null,
  ];
  for (const value of candidates) {
    if (typeof value === 'number' && Number.isFinite(value) && value >= 0)
      return value;
    if (typeof value === 'string') {
      const parsed = Number(value);
      if (Number.isFinite(parsed) && parsed >= 0) return parsed;
    }
  }
  return null;
}

export function GroupListScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const dispatch = useAppDispatch();
  const groups = useAppSelector(selectGroups);
  const [showSearch, setShowSearch] = useState(false);
  const [searchText, setSearchText] = useState('');
  const [memberCountMap, setMemberCountMap] = useState<Record<number, number>>(
    {},
  );
  const requestedGroupIdsRef = useRef<Set<number>>(new Set());

  useFocusEffect(
    useCallback(() => {
      dispatch(loadGroups());
    }, [dispatch]),
  );

  const activeGroups = groups.filter(g => !g.quit);
  const filteredGroups = searchText.trim()
    ? activeGroups.filter(g =>
        (g.remarkGroupName || g.name || '')
          .toLowerCase()
          .includes(searchText.trim().toLowerCase()),
      )
    : activeGroups;

  useEffect(() => {
    activeGroups.forEach(group => {
      const existingCount = resolveMemberCount(group, memberCountMap[group.id]);
      if (existingCount != null || requestedGroupIdsRef.current.has(group.id)) {
        return;
      }
      requestedGroupIdsRef.current.add(group.id);
      groupApi
        .getGroupMembers(group.id)
        .then(res => {
          if (res.code !== 200 || !Array.isArray(res.data)) return;
          const count = res.data.filter(member => !(member as any)?.quit).length;
          setMemberCountMap(prev => {
            if (prev[group.id] === count) return prev;
            return { ...prev, [group.id]: count };
          });
        })
        .catch(() => {});
    });
  }, [activeGroups, memberCountMap]);

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={0}
    >
      <View style={styles.headerBar}>
        <Text style={styles.headerTitle}>{t('group.list.title')}</Text>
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
            onPress={() => navigation.navigate('CreateGroup')}
          >
            <IconFontFallback name="add" size={24} color={colors.text} />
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
            placeholder={t('group.list.searchPlaceholder')}
            autoFocus
          />
        </View>
      ) : null}
      <FlatList
        data={filteredGroups}
        keyExtractor={item => String(item.id)}
        keyboardShouldPersistTaps="handled"
        renderItem={({ item }) => {
          const resolvedCount = resolveMemberCount(item, memberCountMap[item.id]);
          return (
            <TouchableOpacity
            activeOpacity={0.6}
            style={styles.item}
            onPress={() =>
              (navigation.getParent() as any)?.navigate?.('Chat', {
                screen: 'ChatBox',
                params: {
                  chatId: getChatId('GROUP', item.id),
                  type: 'GROUP',
                  targetId: item.id,
                },
              })
            }
          >
            <Avatar
              size={45}
              radius={8}
              uri={resolveAvatarUrl((item as any).headImageThumb || item.headImage)}
              name={item.remarkGroupName || item.name}
              iconName="tab-group"
              style={styles.avatar}
            />
            <View style={styles.itemContent}>
              <Text
                style={styles.name}
                numberOfLines={1}
                ellipsizeMode="tail"
              >
                {item.remarkGroupName || item.name}
              </Text>
              {resolvedCount != null ? (
                <Text style={styles.memberCount}>
                  {t('group.list.memberCount', {
                    count: resolvedCount,
                  })}
                </Text>
              ) : null}
            </View>
            <IconFont
              name="chevron-right"
              size={22}
              color={colors.border}
              style={styles.arrow}
            />
          </TouchableOpacity>
          );
        }}
        ListEmptyComponent={
          <View style={styles.emptyWrap}>
            <Text style={styles.emptyText}>{t('group.list.empty')}</Text>
            <Text style={styles.emptyHint}>{t('group.list.emptyHint')}</Text>
          </View>
        }
      />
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
  item: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 8,
    minHeight: 48,
    backgroundColor: colors.card,
  },
  avatar: {
    marginRight: 15,
  },
  itemContent: { flex: 1 },
  name: { fontSize: 16, fontWeight: '500', color: colors.text },
  memberCount: { fontSize: 12, color: colors.textSecondary, marginTop: 4 },
  arrow: { marginLeft: 4 },
  emptyWrap: { alignItems: 'center', paddingTop: 80 },
  emptyText: { fontSize: 16, color: colors.textSecondary },
  emptyHint: { fontSize: 14, color: colors.textSecondary, marginTop: 8 },
});
