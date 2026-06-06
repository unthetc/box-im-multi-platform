const APP_VERSION = '1.0.0';

export function AboutScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();

  const openUrl = (url: string) => {
    Linking.openURL(url).catch(() => {});
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.about.title')}
        onBack={() => navigation.goBack()}
      />
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={[
          styles.content,
          { paddingBottom: 40 + insets.bottom },
        ]}
      >
        <View style={styles.logoCard}>
          <View style={styles.logoWrap} />
          <Text style={styles.appName}>{t('mine.about.appName')}</Text>
          <View style={styles.versionChip}>
            <Text style={styles.versionChipText}>V{APP_VERSION}</Text>
          </View>
          <Text style={styles.slogan}>{t('mine.about.slogan')}</Text>
        </View>
        <View style={styles.menuCard}>
          <TouchableOpacity
            style={styles.menuItem}
            onPress={() => openUrl(config.PROTOCOL_URL)}
          >
            <Text style={styles.menuItemText}>
              {t('mine.about.userAgreement')}
            </Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
          <View style={styles.menuDivider} />
          <TouchableOpacity
            style={styles.menuItem}
            onPress={() => openUrl(config.PRIVACY_URL)}
          >
            <Text style={styles.menuItemText}>
              {t('mine.about.privacyPolicy')}
            </Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
          <View style={styles.menuDivider} />
          <TouchableOpacity style={styles.menuItem}>
            <Text style={styles.menuItemText}>
              {t('mine.about.checkUpdate')}
            </Text>
            <View style={styles.latestTag}>
              <Text style={styles.latestTagText}>{t('mine.about.latest')}</Text>
            </View>
          </TouchableOpacity>
        </View>
        <Text style={styles.copyright}>{t('mine.about.copyright')}</Text>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  content: { padding: 16, paddingBottom: 40, alignItems: 'center' },
  logoCard: {
    width: '100%',
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 32,
    alignItems: 'center',
    marginBottom: 12,
  },
  logoWrap: {
    width: 72,
    height: 72,
    borderRadius: 16,
    backgroundColor: colors.primary + '20',
    marginBottom: 16,
  },
  appName: { fontSize: 22, fontWeight: '700', color: colors.text },
  versionChip: {
    marginTop: 8,
    paddingHorizontal: 14,
    paddingVertical: 5,
    backgroundColor: colors.primary + '18',
    borderRadius: 12,
  },
  versionChipText: { fontSize: 13, color: colors.primary, fontWeight: '500' },
  slogan: { marginTop: 12, fontSize: 14, color: colors.textSecondary },
  menuCard: {
    width: '100%',
    backgroundColor: colors.card,
    borderRadius: 16,
    overflow: 'hidden',
    marginBottom: 24,
  },
  menuItem: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 14,
    paddingHorizontal: 16,
  },
  menuItemText: { fontSize: 16, color: colors.text },
  menuArrow: { fontSize: 20, color: colors.border },
  menuDivider: {
    height: StyleSheet.hairlineWidth,
    backgroundColor: colors.border,
    marginLeft: 16,
  },
  latestTag: {
    paddingHorizontal: 8,
    paddingVertical: 3,
    backgroundColor: colors.primary + '18',
    borderRadius: 8,
  },
  latestTagText: { fontSize: 11, color: colors.primary },
  copyright: { fontSize: 12, color: colors.textSecondary },
});
