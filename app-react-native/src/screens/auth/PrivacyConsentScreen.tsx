interface PrivacyConsentScreenProps {
  onAccept: () => void;
}

export function PrivacyConsentScreen({ onAccept }: PrivacyConsentScreenProps) {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const { width } = useWindowDimensions();

  const handleAccept = async () => {
    await setItem(STORAGE_KEYS.PRIVACY_CONSENT_ACCEPTED, true);
    onAccept();
  };

  const openProtocol = () => Linking.openURL(config.PROTOCOL_URL);
  const openPrivacy = () => Linking.openURL(config.PRIVACY_URL);

  return (
    <View
      style={[
        styles.container,
        { paddingTop: insets.top, paddingBottom: insets.bottom },
      ]}
    >
      <ScrollView
        contentContainerStyle={[
          styles.scrollContent,
          { maxWidth: width * 0.9 },
        ]}
        showsVerticalScrollIndicator={false}
      >
        <Text style={styles.title}>{t('auth.privacyConsent.title')}</Text>
        <Text style={styles.subtitle}>{t('auth.privacyConsent.subtitle')}</Text>
        <Text style={styles.summary}>{t('auth.privacyConsent.summary')}</Text>
        <View style={styles.linksRow}>
          <TouchableOpacity onPress={openProtocol} activeOpacity={0.7}>
            <Text style={styles.link}>
              {t('auth.privacyConsent.userAgreement')}
            </Text>
          </TouchableOpacity>
          <Text style={styles.and}>{t('auth.privacyConsent.and')}</Text>
          <TouchableOpacity onPress={openPrivacy} activeOpacity={0.7}>
            <Text style={styles.link}>
              {t('auth.privacyConsent.privacyPolicy')}
            </Text>
          </TouchableOpacity>
        </View>
      </ScrollView>
      <View
        style={[styles.footer, { paddingBottom: insets.bottom + spacing.md }]}
      >
        <TouchableOpacity
          style={styles.agreeButton}
          onPress={handleAccept}
          activeOpacity={0.85}
        >
          <Text style={styles.agreeButtonText}>
            {t('auth.privacyConsent.agree')}
          </Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
    justifyContent: 'space-between',
  },
  scrollContent: {
    paddingHorizontal: spacing.lg,
    paddingTop: spacing.xl * 2,
    paddingBottom: spacing.lg,
    alignSelf: 'center',
  },
  title: {
    fontSize: 24,
    fontWeight: '700',
    color: colors.text,
    textAlign: 'center',
    marginBottom: spacing.sm,
  },
  subtitle: {
    fontSize: fontSize.md,
    color: colors.textSecondary,
    textAlign: 'center',
    marginBottom: spacing.lg,
  },
  summary: {
    fontSize: fontSize.sm,
    color: colors.textSecondary,
    lineHeight: 22,
    marginBottom: spacing.lg,
  },
  linksRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    alignItems: 'center',
    justifyContent: 'center',
  },
  link: {
    fontSize: fontSize.md,
    color: colors.primary,
    fontWeight: '600',
  },
  and: {
    fontSize: fontSize.md,
    color: colors.textSecondary,
    marginHorizontal: 4,
  },
  footer: {
    paddingHorizontal: spacing.lg,
    paddingTop: spacing.md,
  },
  agreeButton: {
    height: 48,
    borderRadius: borderRadius.md,
    backgroundColor: colors.primary,
    justifyContent: 'center',
    alignItems: 'center',
  },
  agreeButtonText: {
    fontSize: fontSize.md,
    fontWeight: '600',
    color: colors.card,
  },
});
