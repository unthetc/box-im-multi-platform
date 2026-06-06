function formatSize(size: number): string {
  if (size > 1024 * 1024) return Math.round(size / 1024 / 1024) + 'M';
  if (size > 1024) return Math.round(size / 1024) + 'KB';
  return size + 'B';
}

export function ChatHistoryFileScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const { chatId, type, targetId } = route.params;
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
    chatDb.getMessages(user.id, chatId, page.limit, page.offset).then(setMessages);
  }, [user?.id, chatId]);

  useEffect(() => {
    if (type === 'GROUP') {
      groupApi.getGroupMembers(targetId).then(r => {
        if (r.code === 200 && r.data) setGroupMembers(r.data as GroupMember[]);
      });
    }
  }, [type, targetId]);

  const fileMessages = useMemo(() => {
    const kw = searchText.trim().toLowerCase();
    return messages
      .filter(m => m.type === MESSAGE_TYPE.FILE)
      .filter(m => {
        if (!kw) return true;
        const fc = decodeMessageContent(m).decodedContent.file;
        return fc?.name?.toLowerCase().includes(kw) ?? false;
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

  const onFileOpen = (msg: Message, e: { stopPropagation?: () => void }) => {
    e?.stopPropagation?.();
    const fc = decodeMessageContent(msg).decodedContent.file;
    if (fc?.url) Linking.openURL(fc.url);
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
      : friend?.remarkNickName || friend?.nickName || '';
  };

  const renderItem = ({ item }: { item: Message }) => {
    const decoded = decodeMessageContent(item).decodedContent.file;
    const name = getShowName(item);
    return (
      <TouchableOpacity
        style={styles.row}
        onPress={() => onMessagePress(item)}
        activeOpacity={0.7}
      >
        <View style={styles.fileIcon}>
          <IconFont name="file" size={28} color={colors.text} />
        </View>
        <View style={styles.fileInfo}>
          <Text style={styles.fileName} numberOfLines={1}>
            {decoded?.name ?? t('chat.history.file')}
          </Text>
          <Text style={styles.fileMeta}>
            {name} · {formatSize(decoded?.size ?? 0)}
          </Text>
        </View>
        {decoded?.url ? (
          <TouchableOpacity
            style={styles.openBtn}
            onPress={e => onFileOpen(item, e)}
          >
            <Text style={styles.openBtnText}>{t('chat.history.open')}</Text>
          </TouchableOpacity>
        ) : null}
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
        title={t('chat.history.file')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.searchWrap}>
        <ThemedTextInput
          style={styles.searchInput}
          value={searchText}
          onChangeText={setSearchText}
          placeholder={t('chat.history.searchFilePlaceholder')}
        />
      </View>
      {fileMessages.length > 0 ? (
        <FlatList
          data={fileMessages}
          keyExtractor={item => `${item.id ?? item.tmpId}-${item.sendTime}`}
          renderItem={renderItem}
          keyboardShouldPersistTaps="handled"
          contentContainerStyle={[
            styles.listContent,
            { paddingBottom: 24 + insets.bottom },
          ]}
        />
      ) : (
        <View style={styles.emptyWrap}>
          <Text style={styles.emptyText}>{t('chat.history.emptyFile')}</Text>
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
  listContent: { paddingBottom: 24 },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    padding: 12,
    backgroundColor: colors.card,
    marginBottom: 1,
  },
  fileIcon: {
    width: 44,
    height: 44,
    borderRadius: 8,
    backgroundColor: colors.border,
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 12,
  },
  fileIconText: { fontSize: 24 },
  fileInfo: { flex: 1 },
  fileName: { fontSize: 15, color: colors.text },
  fileMeta: { fontSize: 12, color: colors.placeholder, marginTop: 4 },
  openBtn: { paddingHorizontal: 12, paddingVertical: 6 },
  openBtnText: { fontSize: 14, color: colors.primary },
  emptyWrap: { flex: 1, justifyContent: 'center', alignItems: 'center' },
  emptyText: { fontSize: 15, color: colors.placeholder },
});
