export function FriendRequestListScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const dispatch = useAppDispatch();
  const requests = useAppSelector(selectRequests);
  const mine = useAppSelector(s => s.auth.user);
  const [loading, setLoading] = useState(false);
  const [tabIndex, setTabIndex] = useState(0); // 0: 我收到的 1: 我发起的



  useFocusEffect(
    React.useCallback(() => {
      dispatch(loadRequests());
    }, [dispatch]),
  );

  const handleApprove = async (id: number) => {
    setLoading(true);
    try {
      const res = await friendApi.approveFriendRequest(id);
      if (res.code === 200) {
        dispatch(removeRequest(id));
        // 确保在好友页和搜索中能立刻看到新好友
        dispatch(loadFriends());
        Toast.show(t('friend.request.approvedTip'), { type: 'success' });
      } else {
        Toast.show(res.message ?? t('common.operationFailed'), {
          type: 'error',
        });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.operationFailed'), {
        type: 'error',
      });
    } finally {
      setLoading(false);
    }
  };

  const handleReject = async (id: number) => {
    setLoading(true);
    try {
      const res = await friendApi.rejectFriendRequest(id);
      if (res.code === 200) {
        dispatch(removeRequest(id));
        Toast.show(t('friend.request.rejectedTip'), { type: 'success' });
      } else {
        Toast.show(res.message ?? t('common.operationFailed'), {
          type: 'error',
        });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.operationFailed'), {
        type: 'error',
      });
    } finally {
      setLoading(false);
    }
  };

  const handleRecall = async (id: number, name: string) => {
    setLoading(true);
    try {
      const res = await friendApi.recallFriendRequest(id);
      if (res.code === 200) {
        dispatch(removeRequest(id));
        Toast.show(t('friend.request.recallTip', { name }), {
          type: 'success',
        });
      } else {
        Toast.show(res.message ?? t('common.operationFailed'), {
          type: 'error',
        });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.operationFailed'), {
        type: 'error',
      });
    } finally {
      setLoading(false);
    }
  };

  const mineId = mine?.id;
  const recvRequests = mineId ? requests.filter(r => r.recvId === mineId) : [];
  const sendRequests = mineId ? requests.filter(r => r.sendId === mineId) : [];
  const data = tabIndex === 0 ? recvRequests : sendRequests;

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('friend.request.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.tabs}>
        <TouchableOpacity
          style={[styles.tabItem, tabIndex === 0 && styles.tabItemActive]}
          onPress={() => setTabIndex(0)}
        >
          <Text
            style={[styles.tabText, tabIndex === 0 && styles.tabTextActive]}
          >
            {t('friend.request.receivedTab', { count: recvRequests.length })}
          </Text>
        </TouchableOpacity>
        <TouchableOpacity
          style={[styles.tabItem, tabIndex === 1 && styles.tabItemActive]}
          onPress={() => setTabIndex(1)}
        >
          <Text
            style={[styles.tabText, tabIndex === 1 && styles.tabTextActive]}
          >
            {t('friend.request.sentTab', { count: sendRequests.length })}
          </Text>
        </TouchableOpacity>
      </View>
      <FlatList
        data={data}
        keyExtractor={item => String(item.id)}
        renderItem={({ item }) => (
          <RequestItem
            item={item}
            mineId={mineId ?? 0}
            loading={loading}
            onApprove={handleApprove}
            onReject={handleReject}
            onRecall={handleRecall}
            t={t}
          />
        )}
        ListEmptyComponent={
          <Text style={styles.empty}>{t('friend.request.empty')}</Text>
        }
        contentContainerStyle={{ paddingBottom: insets.bottom + 12 }}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  tabs: {
    flexDirection: 'row',
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  tabItem: {
    flex: 1,
    paddingVertical: 10,
    alignItems: 'center',
    justifyContent: 'center',
  },
  tabItemActive: { borderBottomWidth: 2, borderBottomColor: colors.primary },
  tabText: { fontSize: 14, color: colors.textSecondary },
  tabTextActive: { color: colors.primary, fontWeight: '600' },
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
  reason: { fontSize: 14, color: colors.textSecondary, marginTop: 4 },
  status: { fontSize: 12, color: colors.placeholder, marginTop: 4 },
  actions: { flexDirection: 'row', gap: 8 },
  btn: { paddingHorizontal: 14, paddingVertical: 8, borderRadius: 6 },
  btnReject: { backgroundColor: colors.border },
  btnApprove: { backgroundColor: colors.primary },
  btnTextReject: { color: colors.textSecondary, fontSize: 14 },
  btnTextApprove: { color: colors.card, fontSize: 14 },
  empty: { textAlign: 'center', color: colors.placeholder, padding: 24 },
});

interface RequestItemProps {
  item: FriendRequest;
  mineId: number;
  loading: boolean;
  onApprove: (id: number) => void;
  onReject: (id: number) => void;
  onRecall: (id: number, name: string) => void;
  t: (key: string, opts?: object) => string;
}

function RequestItem({
  item,
  mineId,
  loading,
  onApprove,
  onReject,
  onRecall,
  t,
}: RequestItemProps) {
  const isSender = item.sendId === mineId;
  const displayName = isSender
    ? item.recvNickName || item.recvId
    : item.sendNickName || item.sendId;
  const mainText = isSender
    ? t('friend.request.requestSent')
    : t('friend.request.requestRecv');
  const remarkText = item.remark
    ? `${isSender ? t('common.me') : item.sendNickName || ''}: ${item.remark}`
    : item.reason || '';
  const statusText = t('friend.request.pending');

  return (
    <View style={styles.item}>
      <Avatar
        size={44}
        radius={8}
        name={String(displayName)}
        style={styles.avatar}
        textColor={colors.card}
        backgroundColor={colors.primary}
      />
      <View style={styles.itemContent}>
        <Text style={styles.name}>{displayName}</Text>
        <Text style={styles.reason} numberOfLines={2}>
          {mainText}
        </Text>
        {remarkText ? (
          <Text style={styles.reason} numberOfLines={2}>
            {remarkText}
          </Text>
        ) : null}
        <Text style={styles.status}>{statusText}</Text>
      </View>
      <View style={styles.actions}>
        {isSender ? (
          <TouchableOpacity
            style={[styles.btn, styles.btnReject]}
            onPress={() => onRecall(item.id, String(displayName))}
            disabled={loading}
          >
            <Text style={styles.btnTextReject}>
              {t('friend.request.recall')}
            </Text>
          </TouchableOpacity>
        ) : (
          <>
            <TouchableOpacity
              style={[styles.btn, styles.btnReject]}
              onPress={() => onReject(item.id)}
              disabled={loading}
            >
              <Text style={styles.btnTextReject}>
                {t('friend.request.reject')}
              </Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[styles.btn, styles.btnApprove]}
              onPress={() => onApprove(item.id)}
              disabled={loading}
            >
              <Text style={styles.btnTextApprove}>
                {t('friend.request.approve')}
              </Text>
            </TouchableOpacity>
          </>
        )}
      </View>
    </View>
  );
}
