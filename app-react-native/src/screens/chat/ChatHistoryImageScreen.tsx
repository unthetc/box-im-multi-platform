export function ChatHistoryImageScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const { chatId, type, targetId } = route.params;
  const user = useAppSelector(s => s.auth.user);
  const [messages, setMessages] = useState<Message[]>([]);

  useEffect(() => {
    if (!user?.id || !chatId) {
      setMessages([]);
      return;
    }
    const page = createHistoryPageParams();
    chatDb.getMessages(user.id, chatId, page.limit, page.offset).then(setMessages);
  }, [user?.id, chatId]);

  const mediaMessages = useMemo(() => {
    return messages
      .filter(
        m => m.type === MESSAGE_TYPE.IMAGE || m.type === MESSAGE_TYPE.VIDEO,
      )
      .reverse();
  }, [messages]);

  const getThumbUrl = (m: Message): string | null => {
    const decoded = decodeMessageContent(m);
    const image = decoded.decodedContent.image;
    const video = decoded.decodedContent.video;
    return resolveAvatarUrl(image?.thumbUrl ?? image?.url ?? video?.coverUrl ?? video?.url) ?? null;
  };

  const onItemPress = (msg: Message) => {
    if (msg.id) {
      navigation.navigate('ChatBox', {
        chatId,
        type,
        targetId,
        targetMessageId: msg.id,
      });
    }
  };

  const numColumns = 3;
  const { width } = Dimensions.get('window');
  const gap = 4;
  const size = (width - gap * (numColumns + 1)) / numColumns;

  const renderItem = ({ item }: { item: Message }) => {
    const thumb = getThumbUrl(item);
    const isVideo = item.type === MESSAGE_TYPE.VIDEO;
    return (
      <TouchableOpacity
        style={[styles.item, { width: size, height: size, margin: gap / 2 }]}
        onPress={() => onItemPress(item)}
        activeOpacity={0.8}
      >
        {thumb ? (
          <Image
            source={{ uri: thumb }}
            style={styles.thumb}
            resizeMode="cover"
          />
        ) : (
          <View style={[styles.thumb, styles.thumbPlaceholder]}>
            <Text style={styles.placeholderText}>?</Text>
          </View>
        )}
        {isVideo ? (
          <View style={styles.videoBadge}>
            <IconFont name="play" size={14} color={colors.card} />
          </View>
        ) : null}
      </TouchableOpacity>
    );
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('chat.history.imageVideo')}
        onBack={() => navigation.goBack()}
      />
      {mediaMessages.length > 0 ? (
        <FlatList
          data={mediaMessages}
          keyExtractor={item => `${item.id ?? item.tmpId}-${item.sendTime}`}
          renderItem={renderItem}
          numColumns={numColumns}
          contentContainerStyle={[
            styles.listContent,
            { paddingBottom: 24 + insets.bottom },
          ]}
        />
      ) : (
        <View style={styles.emptyWrap}>
          <Text style={styles.emptyText}>{t('chat.history.emptyImage')}</Text>
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  listContent: { padding: 4, paddingBottom: 24 },
  item: { borderRadius: 4, overflow: 'hidden' },
  thumb: { width: '100%', height: '100%' },
  thumbPlaceholder: {
    backgroundColor: colors.border,
    justifyContent: 'center',
    alignItems: 'center',
  },
  placeholderText: { fontSize: 24, color: colors.placeholder },
  videoBadge: {
    position: 'absolute',
    right: 4,
    bottom: 4,
    backgroundColor: 'rgba(0,0,0,0.5)',
    padding: 4,
    borderRadius: 4,
  },
  videoBadgeText: { color: colors.card, fontSize: 12 },
  emptyWrap: { flex: 1, justifyContent: 'center', alignItems: 'center' },
  emptyText: { fontSize: 15, color: colors.placeholder },
});
