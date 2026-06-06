const REASON_KEYS: Record<number, string> = {
  1: 'harassment',
  2: 'fraud',
  3: 'badContent',
  99: 'other',
};
import type { MineStackParamList } from '../../navigation/types';

type Nav = NativeStackNavigationProp<MineStackParamList, 'ComplaintHistory'>;

const TAB_KEYS = ['pending', 'processed'] as const;

export function ComplaintHistoryScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const [tabIndex, setTabIndex] = useState(0);
  const [lists, setLists] = useState<
    {
      items: ComplaintItem[];
      loading: boolean;
      noMore: boolean;
      maxPageId: number;
    }[]
  >([
    { items: [], loading: false, noMore: false, maxPageId: -1 },
    { items: [], loading: false, noMore: false, maxPageId: -1 },
  ]);

  const current = lists[tabIndex];

  const loadNext = async (index: number) => {
    setLists(prev =>
      prev.map((tab, i) => (i === index ? { ...tab, loading: true } : tab)),
    );
    try {
      const status = index + 1;
      const res = await getComplaintPage(status, lists[index].maxPageId);
      if (res.code === 200 && res.data) {
        const newItems = res.data as ComplaintItem[];
        setLists(prev =>
          prev.map((tab, i) =>
            i === index
              ? {
                  items: [...tab.items, ...newItems],
                  loading: false,
                  noMore: newItems.length < 10,
                  maxPageId:
                    newItems.length > 0
                      ? newItems[newItems.length - 1].id
                      : tab.maxPageId,
                }
              : tab,
          ),
        );
      } else {
        setLists(prev =>
          prev.map((tab, i) =>
            i === index ? { ...tab, loading: false } : tab,
          ),
        );
      }
    } catch {
      setLists(prev =>
        prev.map((tab, i) => (i === index ? { ...tab, loading: false } : tab)),
      );
    }
  };

  useEffect(() => {
    if (!current.loading && !current.noMore && current.items.length === 0) {
      loadNext(tabIndex);
    }
    // line react-hooks/exhaustive-deps
  }, [tabIndex]);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.complaint.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.tabRow}>
        {TAB_KEYS.map((key, index) => (
          <TouchableOpacity
            key={key}
            style={[styles.tab, tabIndex === index && styles.tabActive]}
            onPress={() => setTabIndex(index)}
          >
            <Text
              style={[
                styles.tabText,
                tabIndex === index && styles.tabTextActive,
              ]}
            >
              {t(`mine.complaint.${key}`)}
            </Text>
          </TouchableOpacity>
        ))}
      </View>
      <ScrollView
        style={styles.body}
        contentContainerStyle={[
          styles.bodyContent,
          { paddingBottom: 32 + insets.bottom },
        ]}
      >
        {current.loading && current.items.length === 0 ? (
          <ActivityIndicator color={colors.primary} />
        ) : current.items.length === 0 ? (
          <Text style={styles.emptyText}>{t('mine.complaint.empty')}</Text>
        ) : (
          current.items.map(item => (
            <View key={item.id} style={styles.card}>
              <View style={styles.cardHeader}>
                <Text style={styles.cardTitle}>{item.targetName}</Text>
              </View>
              <View style={styles.cardRow}>
                <Text style={styles.cardLabel}>
                  {t('mine.complaint.reasonLabel')}
                </Text>
                <Text style={styles.cardValue}>
                  {REASON_KEYS[item.type]
                    ? t(`complaintReason.${REASON_KEYS[item.type]}`)
                    : ''}
                </Text>
              </View>
              <View style={styles.cardRow}>
                <Text style={styles.cardLabel}>
                  {t('mine.complaint.timeLabel')}
                </Text>
                <Text style={styles.cardValue}>{item.createTime}</Text>
              </View>
              <View style={styles.cardRow}>
                <Text style={styles.cardLabel}>
                  {t('mine.complaint.contentLabel')}
                </Text>
                <Text style={styles.cardValue}>{item.content}</Text>
              </View>
              {tabIndex === 1 && item.resolvedSummary ? (
                <View style={styles.resultWrap}>
                  <Text style={styles.resultLabel}>
                    {t('mine.complaint.resultLabel')}
                  </Text>
                  <Text style={styles.resultText}>{item.resolvedSummary}</Text>
                </View>
              ) : null}
            </View>
          ))
        )}
        {!current.noMore && current.items.length > 0 ? (
          <TouchableOpacity
            style={styles.loadMoreBtn}
            onPress={() => {
              if (!current.loading) loadNext(tabIndex);
            }}
            disabled={current.loading}
          >
            <Text style={styles.loadMoreText}>
              {current.loading ? t('common.loading') : t('common.loadMore')}
            </Text>
          </TouchableOpacity>
        ) : null}
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  tabRow: { flexDirection: 'row', backgroundColor: colors.card },
  tab: { flex: 1, paddingVertical: 14, alignItems: 'center' },
  tabActive: {},
  tabText: { fontSize: 15, color: colors.textSecondary },
  tabTextActive: { color: colors.primary, fontWeight: '600' },
  body: { flex: 1 },
  bodyContent: { flexGrow: 1, padding: 16, paddingBottom: 32 },
  emptyText: { fontSize: 15, color: colors.textSecondary },
  card: {
    backgroundColor: colors.card,
    borderRadius: 12,
    padding: 12,
    marginBottom: 12,
  },
  cardHeader: { marginBottom: 4 },
  cardTitle: { fontSize: 16, fontWeight: '600', color: colors.text },
  cardRow: { flexDirection: 'row', marginTop: 4 },
  cardLabel: { fontSize: 13, color: colors.textSecondary },
  cardValue: { flex: 1, fontSize: 13, color: colors.text, marginLeft: 4 },
  resultWrap: {
    marginTop: 8,
    padding: 8,
    borderRadius: 6,
    backgroundColor: colors.background,
  },
  resultLabel: { fontSize: 13, color: colors.textSecondary, marginBottom: 2 },
  resultText: { fontSize: 13, color: colors.text },
  loadMoreBtn: {
    marginTop: 8,
    alignSelf: 'center',
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderRadius: 999,
    borderWidth: 1,
    borderColor: colors.border,
  },
  loadMoreText: { fontSize: 13, color: colors.textSecondary },
});
