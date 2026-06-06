export function RealNameScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.realname.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.card}>
        <Text style={styles.desc}>{t('mine.realname.description')}</Text>
        <Text style={styles.tip}>{t('mine.realname.tip')}</Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  card: {
    margin: 16,
    padding: 20,
    backgroundColor: colors.card,
    borderRadius: 12,
  },
  desc: { fontSize: 15, color: colors.text, lineHeight: 24 },
  tip: { fontSize: 14, color: colors.placeholder, marginTop: 16 },
});
