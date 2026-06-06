export function UserSearchScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const dispatch = useAppDispatch();
  const user = useAppSelector(s => s.auth.user);
  const friends = useAppSelector(selectFriends);
  const requests = useAppSelector(selectRequests);
  const [keyword, setKeyword] = useState('');
  const [list, setList] = useState<UserSearchItem[]>([]);
  const [loading, setLoading] = useState(false);
  const [hasSearched, setHasSearched] = useState(false);

  React.useEffect(() => {
    dispatch(loadFriends());
    dispatch(loadRequests());
  }, [dispatch]);

  const onSearch = async () => {
    const k = keyword.trim();
    if (!k) return;
    setLoading(true);
    try {
      const res = await friendApi.searchUser(k);
      if (res.code === 200 && res.data) {
        const currentUserId = user?.id ?? 0;
        const filtered = (res.data as UserSearchItem[]).filter(
          item => item.id !== currentUserId,
        );
        setList(filtered);
      } else {
        setList([]);
      }
    } catch {
      setList([]);
    } finally {
      setHasSearched(true);
      setLoading(false);
    }
  };

  const onAddFriend = (item: UserSearchItem) => {
    if (!item?.id) {
      Toast.show(t('friend.searchUserError'), { type: 'error' });
      return;
    }
    navigation.navigate('FriendApply', {
      userId: item.id,
      nickName: item.nickName || item.userName,
    });
  };

  const renderItem = ({ item }: { item: UserSearchItem }) => (
    <UserItem
      item={item}
      currentUserId={user?.id ?? 0}
      friends={friends}
      requests={requests}
      navigation={navigation}
      onAddFriend={onAddFriend}
    />
  );

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top }]}
      behavior={Platform.OS === 'ios' ? 'padding' : 'height'}
    >
      <NavHeader
        title={t('friend.search.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.searchRow}>
        <ThemedTextInput
          style={styles.input}
          value={keyword}
          onChangeText={setKeyword}
          placeholder={t('friend.search.placeholder')}
          onSubmitEditing={onSearch}
          returnKeyType="search"
        />
        <TouchableOpacity
          style={styles.searchBtn}
          onPress={onSearch}
          disabled={loading}
        >
          <Text style={styles.searchBtnText}>{t('friend.search.search')}</Text>
        </TouchableOpacity>
      </View>
      <FlatList
        data={list}
        keyExtractor={item => String(item.id)}
        renderItem={renderItem}
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={[
          styles.listContent,
          { paddingBottom: 12 + insets.bottom },
          list.length === 0 && styles.listContentEmpty,
        ]}
        ListEmptyComponent={
          !hasSearched ? (
            <Text style={styles.empty}>{t('friend.search.emptyHint')}</Text>
          ) : keyword.trim() ? (
            <Text style={styles.empty}>
              {loading ? t('common.searching') : t('friend.search.empty')}
            </Text>
          ) : (
            <Text style={styles.empty}>{t('friend.search.emptyHint')}</Text>
          )
        }
      />
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  searchRow: {
    flexDirection: 'row',
    padding: 12,
    gap: 8,
    backgroundColor: colors.card,
  },
  input: { flex: 1, minHeight: 40, height: 40 },
  searchBtn: {
    justifyContent: 'center',
    paddingHorizontal: 16,
    backgroundColor: colors.primary,
    borderRadius: 8,
  },
  searchBtnText: { color: colors.card, fontSize: 15 },
  item: {
    flexDirection: 'row',
    alignItems: 'center',
    padding: 16,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
    backgroundColor: colors.card,
  },
  avatar: {
    marginRight: 12,
  },
  itemContent: { flex: 1 },
  name: { fontSize: 16, color: colors.text },
  userName: { fontSize: 14, color: colors.textSecondary, marginTop: 2 },
  addBtn: {
    paddingHorizontal: 14,
    paddingVertical: 8,
    backgroundColor: colors.primary,
    borderRadius: 6,
  },
  addBtnDisabled: { backgroundColor: colors.border },
  addBtnText: { color: colors.card, fontSize: 14 },
  empty: { textAlign: 'center', color: colors.placeholder, padding: 24 },
  listContent: {
    flexGrow: 1,
    paddingBottom: 12,
  },
  listContentEmpty: {
    justifyContent: 'center',
  },
});

interface UserItemProps {
  item: UserSearchItem;
  currentUserId: number;
  friends: Friend[];
  requests: FriendRequest[];
  navigation: Nav;
  onAddFriend: (item: UserSearchItem) => void;
}

function UserItem({
  item,
  currentUserId,
  friends,
  requests,
  navigation,
  onAddFriend,
}: UserItemProps) {
  const { t } = useTranslation();
  const isSelf = item.id === currentUserId;
  const isFriend = friends.some(f => f.id === item.id && !f.deleted);
  const isWaitingApprove = requests.some(r => r.recvId === item.id);

  let actionText = t('friend.request.addFriend');
  let disabled = false;
  if (isSelf) {
    actionText = t('friend.request.self');
    disabled = true;
  } else if (isFriend) {
    actionText = t('friend.search.alreadyFriend');
    disabled = true;
  } else if (isWaitingApprove) {
    actionText = t('friend.request.waiting');
    disabled = true;
  }

  return (
    <TouchableOpacity
      style={styles.item}
      activeOpacity={0.85}
      onPress={() => {
        if (isFriend) {
          navigation.navigate('FriendDetail', { friendId: item.id });
          return;
        }
        if (!disabled) {
          onAddFriend(item);
        }
      }}
    >
      <Avatar
        uri={item.headImage}
        size={44}
        radius={8}
        name={item.nickName || item.userName || '?'}
        style={styles.avatar}
        textColor={colors.card}
        backgroundColor={colors.primary}
      />
      <View style={styles.itemContent}>
        <Text style={styles.name}>{item.nickName || item.userName}</Text>
        <Text style={styles.userName}>@{item.userName}</Text>
      </View>
      <TouchableOpacity
        style={[styles.addBtn, disabled && styles.addBtnDisabled]}
        onPress={() => onAddFriend(item)}
        disabled={disabled}
      >
        <Text style={styles.addBtnText}>{actionText}</Text>
      </TouchableOpacity>
    </TouchableOpacity>
  );
}
