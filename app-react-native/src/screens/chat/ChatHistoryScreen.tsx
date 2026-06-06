function formatTime(ts: number, yesterdayLabel: string): string {
  if (!ts) return '';
  const d = new Date(ts);
  const now = new Date();
  const sameDay = d.toDateString() === now.toDateString();
  if (sameDay) {
    return d.toLocaleTimeString('zh-CN', {
      hour: '2-digit',
      minute: '2-digit',
    });
  }
  const yesterday = new Date(now);
  yesterday.setDate(yesterday.getDate() - 1);
  if (d.toDateString() === yesterday.toDateString()) {
    return (
      yesterdayLabel +
      ' ' +
      d.toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit' })
    );
  }
  return (
    d.toLocaleDateString('zh-CN', { month: '2-digit', day: '2-digit' }) +
    ' ' +
    d.toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit' })
  );
}

export function ChatHistoryScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const { chatId, type, targetId } = route.params;
  const chat = useAppSelector(selectChatByInfo(type, targetId));
  const user = useAppSelector(s => s.auth.user);
  const friends = useAppSelector(s => s.friend.friends);
  const [searchText, setSearchText] = useState('');
  const [messages, setMessages] = useState<Message[]>([]);
  const [groupMembers, setGroupMembers] = useState<GroupMember[]>([]);
  const friend =
    type === 'PRIVATE' ? friends.find(f => f.id === targetId) : null;

  useEffect(() => {
    if (!user?.id || !chatId) {
      setMessages([]);
      return;
    }
    const page = createHistoryPageParams();
    chatDb.getMessages(user.id, chatId, page.limit, page.offset).then(list => {
      setMessages(list);
    });
  }, [user?.id, chatId]);

  useEffect(() => {
    if (type === 'GROUP') {
      groupApi.getGroupMembers(targetId).then(r => {
        if (r.code === 200 && r.data) setGroupMembers(r.data as GroupMember[]);
      });
    }
  }, [type, targetId]);

  const filteredMessages = useMemo(() => {
    const kw = searchText.trim().toLowerCase();
    if (!kw) return [];
    return messages
      .filter(m => {
        if (m.type === MESSAGE_TYPE.TEXT) {
          return (m.content ?? '').toLowerCase().includes(kw);
        }
        if (m.type === MESSAGE_TYPE.FILE) {
          const fc = decodeMessageContent(m).decodedContent.file;
          return fc?.name?.toLowerCase().includes(kw) ?? false;
        }
        return false;
      })
      .reverse();
  }, [messages, searchText]);

  const onMessagePress = (msg: Message) => {
    if (msg.id) {
      navigation.navigate('ChatBox', {
        chatId,
        type,
        targetId,
        targetMessageId: msg.id,
      });
    }
  };

  const goToFile = () => {
    navigation.navigate('ChatHistoryFile', { chatId, type, targetId });
  };

  const goToImage = () => {
    navigation.navigate('ChatHistoryImage', { chatId, type, targetId });
  };

  const getShowName = (msg: Message): string => {
    if (type === 'GROUP') {
      const member = groupMembers.find(m => m.userId === msg.sendId);
      return (
        member?.remarkNickName || member?.nickName || msg.senderName || '?'
      );
    }
    return msg.selfSend
      ? user?.nickName || t('common.me')
      : friend?.remarkNickName || friend?.nickName || chat?.showName || '';
  };

  const renderMessage = (msg: Message) => {
    const name = getShowName(msg);
    let content = '';
    if (msg.type === MESSAGE_TYPE.TEXT) {
      content = msg.content ?? '';
    } else if (msg.type === MESSAGE_TYPE.FILE) {
      const fc = decodeMessageContent(msg).decodedContent.file;
      content = t('chat.message.file') + ' ' + (fc?.name ?? '');
    } else if (msg.type === MESSAGE_TYPE.LOCATION) {
      const loc = decodeMessageContent(msg).decodedContent.location;
      content = `${t('chat.message.location')} ${loc?.address ?? ''}`.trim();
    }
    return (
      <TouchableOpacity
        style={styles.msgRow}
        onPress={() => onMessagePress(msg)}
        activeOpacity={0.7}
      >
        <Avatar
          size={40}
          radius={8}
          name={name || '?'}
          style={styles.msgAvatar}
          textColor={colors.card}
          backgroundColor={colors.primary}
        />
        <View style={styles.msgContent}>
          <View style={styles.msgTop}>
            <Text style={styles.msgName}>{name}</Text>
            <Text style={styles.msgTime}>
              {formatTime(msg.sendTime ?? 0, t('common.yesterday'))}
            </Text>
          </View>
          <Text style={styles.msgText} numberOfLines={3}>
            {content}
          </Text>
        </View>
      </TouchableOpacity>
    );
  };

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={0}
    >
      <NavHeader
        title={t('chat.history.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.searchWrap}>
        <ThemedTextInput
          style={styles.searchInput}
          value={searchText}
          onChangeText={setSearchText}
          placeholder={t('chat.history.searchPlaceholder')}
          returnKeyType="search"
        />
      </View>
      {!searchText.trim() ? (
        <View style={styles.tipsWrap}>
          <Text style={styles.tipText}>{t('chat.history.searchHint')}</Text>
          <View style={styles.tabsRow}>
            <TouchableOpacity style={styles.tab} onPress={goToFile}>
              <IconFont name="file" size={22} color={colors.text} />
              <Text style={styles.tabName}>{t('chat.history.file')}</Text>
            </TouchableOpacity>
            <TouchableOpacity style={styles.tab} onPress={goToImage}>
              <IconFont name="picture" size={22} color={colors.text} />
              <Text style={styles.tabName}>{t('chat.history.imageVideo')}</Text>
            </TouchableOpacity>
          </View>
        </View>
      ) : filteredMessages.length > 0 ? (
        <FlatList
          data={filteredMessages}
          keyExtractor={item =>
            `${item.id ?? item.tmpId ?? ''}-${item.sendTime}`
          }
          renderItem={({ item }) => renderMessage(item)}
          contentContainerStyle={[
            styles.listContent,
            { paddingBottom: 24 + insets.bottom },
          ]}
          ListEmptyComponent={null}
          keyboardShouldPersistTaps="handled"
        />
      ) : (
        <View style={styles.emptyWrap}>
          <Text style={styles.emptyText}>
            {t('chat.history.noResult', { keyword: searchText })}
          </Text>
        </View>
      )}
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  searchWrap: {
    padding: 12,
    backgroundColor: colors.card,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  searchInput: { minHeight: 40, height: 40 },
  tipsWrap: { flex: 1, padding: 24, alignItems: 'center' },
  tipText: { fontSize: 14, color: colors.placeholder, marginBottom: 24 },
  tabsRow: { flexDirection: 'row', gap: 24 },
  tab: {
    paddingVertical: 20,
    paddingHorizontal: 28,
    backgroundColor: colors.card,
    borderRadius: 12,
    alignItems: 'center',
    minWidth: 100,
  },
  tabIcon: { fontSize: 32, marginBottom: 8 },
  tabName: { fontSize: 14, color: colors.text },
  listContent: { paddingBottom: 24 },
  msgRow: {
    flexDirection: 'row',
    padding: 12,
    backgroundColor: colors.card,
    marginBottom: 1,
  },
  msgAvatar: {
    marginRight: 12,
  },
  msgContent: { flex: 1 },
  msgTop: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 4,
  },
  msgName: { fontSize: 14, color: colors.textSecondary },
  msgTime: { fontSize: 12, color: colors.placeholder },
  msgText: { fontSize: 15, color: colors.text },
  emptyWrap: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    padding: 24,
  },
  emptyText: { fontSize: 15, color: colors.placeholder },
});
