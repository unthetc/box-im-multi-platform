const atobFn =
      typeof globalThis !== 'undefined'
        ? (globalThis as unknown as { atob?: (s: string) => string }).atob
        : undefined;
    if (!atobFn) return str;
    const binary = atobFn(str);
    if (typeof TextDecoder !== 'undefined') {
      const bytes = new Uint8Array(binary.length);
      for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
      return new TextDecoder('utf-8').decode(bytes);
    }
    try {
      return decodeURIComponent(escape(binary));
    } catch {
      return binary;
    }
  } catch {
    return str;
  }
}

export function SystemNotificationContentScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const { id, title } = route.params;
  const [loading, setLoading] = useState(true);
  const [contentType, setContentType] = useState<number>(0);
  const [richText, setRichText] = useState('');
  const [externLink, setExternLink] = useState('');

  useEffect(() => {
    messageApi
      .getSystemContent(id)
      .then(res => {
        if (res.code === 200 && res.data) {
          const d = res.data;
          setContentType(d.contentType ?? 0);
          setExternLink(d.externLink ?? '');
          if (d.richText) {
            try {
              setRichText(base64DecodeUtf8(d.richText));
            } catch {
              setRichText(d.richText);
            }
          }
        }
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  }, [id]);

  if (loading) {
    return (
      <View
        style={[styles.container, styles.center, { paddingTop: insets.top }]}
      >
        <NavHeader title={title} onBack={() => navigation.goBack()} />
        <ActivityIndicator
          size="large"
          color={colors.primary}
          style={styles.loader}
        />
      </View>
    );
  }

  if (contentType === 1 && externLink) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <NavHeader title={title} onBack={() => navigation.goBack()} />
        <View style={styles.externWrap}>
          <Text style={styles.externHint}>{t('chat.system.externalLink')}</Text>
          <TouchableOpacity
            style={styles.externBtn}
            onPress={() => Linking.openURL(externLink)}
          >
            <Text style={styles.externBtnText}>
              {t('chat.system.openInBrowser')}
            </Text>
          </TouchableOpacity>
        </View>
      </View>
    );
  }

  const plainText = richText ? htmlToPlainText(richText) : '';

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader title={title} onBack={() => navigation.goBack()} />
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={[
          styles.scrollContent,
          { paddingBottom: 40 + insets.bottom },
        ]}
        showsVerticalScrollIndicator
      >
        <Text style={styles.bodyText}>
          {plainText || t('chat.system.noContent')}
        </Text>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  center: { justifyContent: 'center' },
  loader: { marginTop: 24 },
  scroll: { flex: 1 },
  scrollContent: { padding: 20, paddingBottom: 40 },
  bodyText: { fontSize: 16, color: colors.text, lineHeight: 24 },
  externWrap: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    padding: 24,
  },
  externHint: { fontSize: 15, color: colors.textSecondary, marginBottom: 16 },
  externBtn: {
    paddingHorizontal: 24,
    paddingVertical: 12,
    backgroundColor: colors.primary,
    borderRadius: 8,
  },
  externBtnText: { color: colors.card, fontSize: 16, fontWeight: '500' },
});
