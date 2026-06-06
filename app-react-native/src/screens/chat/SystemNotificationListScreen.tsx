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

export function SystemNotificationListScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const dispatch = useAppDispatch();
  const systemChat = useAppSelector(selectChatByInfo('SYSTEM', 0));
  const userId = useAppSelector(s => s.auth.user?.id);
  const [messages, setMessages] = useState<Message[]>([]);

  useEffect(() => {
    if (!userId) {
      setMessages([]);
      return;
    }
    const systemChatId = getChatId('SYSTEM', 0);
    chatDb.getMessages(userId, systemChatId, 500, 0).then(list => {
      setMessages(
        list.filter(
          m =>
            m.type === MESSAGE_TYPE.SYSTEM_MESSAGE ||
            m.type === MESSAGE_TYPE.TIP_TIME,
        ),
      );
    });
  }, [userId]);

  useEffect(() => {
    dispatch(resetUnreadCount({ type: 'SYSTEM', targetId: 0 }));
    const maxSeq = messages.reduce(
      (max, m) => (m.seqNo != null && m.seqNo > max ? m.seqNo : max),
      0,
    );
    if (maxSeq > 0) {
      messageApi.readedSystemMessage(maxSeq).catch(() => {});
    }
  }, [dispatch, messages]);

  const onPressMessage = (msg: Message) => {
    if (msg.type !== MESSAGE_TYPE.SYSTEM_MESSAGE || !msg.id) return;
    navigation.navigate('SystemNotificationContent', {
      id: msg.id,
      title: msg.title ?? t('chat.system.title'),
    });
  };

  const renderItem = ({ item }: { item: Message }) => {
    if (item.type === MESSAGE_TYPE.TIP_TIME) {
      const sendTime =
        (item as Message & { sendTime?: number }).sendTime ?? item.sendTime;
      return (
        <View style={styles.tipRow}>
          <Text style={styles.tipText}>{formatTime(sendTime)}</Text>
        </View>
      );
    }
    if (item.type === MESSAGE_TYPE.SYSTEM_MESSAGE) {
      return (
        <TouchableOpacity
          activeOpacity={0.8}
          style={styles.card}
          onPress={() => onPressMessage(item)}
        >
          <Text style={styles.cardTitle} numberOfLines={1}>
            {item.title ?? t('chat.system.title')}
          </Text>
          {item.coverUrl ? (
            <Image
              source={{ uri: item.coverUrl }}
              style={styles.cover}
              resizeMode="cover"
            />
          ) : null}
          {item.intro ? (
            <Text style={styles.intro} numberOfLines={3}>
              {item.intro}
            </Text>
          ) : null}
          <Text style={styles.detailLink}>{t('chat.system.viewDetail')}</Text>
        </TouchableOpacity>
      );
    }
    return null;
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('chat.system.title')}
        onBack={() => navigation.goBack()}
      />
      <FlatList
        data={messages}
        keyExtractor={item =>
          item.type === MESSAGE_TYPE.TIP_TIME
            ? `time_${item.sendTime}`
            : `msg_${item.id ?? item.tmpId}_${item.sendTime}`
        }
        renderItem={renderItem}
        contentContainerStyle={[
          styles.listContent,
          { paddingBottom: 40 + insets.bottom },
        ]}
        ListEmptyComponent={
          <View style={styles.empty}>
            <Text style={styles.emptyText}>{t('chat.system.empty')}</Text>
          </View>
        }
      />
    </View>
  );
}

const { width } = Dimensions.get('window');

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  listContent: { padding: 20, paddingBottom: 40 },
  tipRow: { alignItems: 'center', marginVertical: 8 },
  tipText: { fontSize: 12, color: colors.textSecondary },
  card: {
    backgroundColor: colors.card,
    borderRadius: 8,
    marginHorizontal: 20,
    marginBottom: 24,
    paddingHorizontal: 20,
    paddingVertical: 8,
    overflow: 'hidden',
  },
  cardTitle: {
    fontSize: 16,
    fontWeight: '600',
    color: colors.text,
    paddingVertical: 12,
    textAlign: 'center',
  },
  cover: {
    width: width - 80 - 40,
    height: 180,
    alignSelf: 'center',
    marginVertical: 8,
    borderRadius: 4,
  },
  intro: {
    fontSize: 14,
    color: colors.textSecondary,
    paddingVertical: 12,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  detailLink: {
    fontSize: 13,
    color: colors.primary,
    paddingVertical: 12,
  },
  empty: { alignItems: 'center', paddingTop: 60 },
  emptyText: { fontSize: 15, color: colors.textSecondary },
});
