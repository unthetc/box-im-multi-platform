export function PrivacySettingsScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.privacy.title')}
        onBack={() => navigation.goBack()}
      />
      <ScrollView
        style={styles.content}
        contentContainerStyle={{ paddingBottom: insets.bottom + 16 }}
      >
        <View style={styles.block}>
          <Text style={styles.blockTitle}>{t('mine.privacy.policyTitle')}</Text>
          <Text style={styles.body}>{t('mine.privacy.description')}</Text>
        </View>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  content: { flex: 1 },
  block: {
    margin: 16,
    padding: 20,
    backgroundColor: colors.card,
    borderRadius: 12,
  },
  blockTitle: {
    fontSize: 17,
    fontWeight: '600',
    color: colors.text,
    marginBottom: 12,
  },
  body: { fontSize: 15, color: colors.text, lineHeight: 24 },
});
