interface PrivacyConsentModalProps {
  visible: boolean;
  onAccept: () => void;
}

export function PrivacyConsentModal({
  visible,
  onAccept,
}: PrivacyConsentModalProps) {
  const { t } = useTranslation();

  const handleAccept = async () => {
    await setItem(STORAGE_KEYS.PRIVACY_CONSENT_ACCEPTED, true);
    onAccept();
  };

  const handleReject = () => {
    if (Platform.OS === 'android') {
      BackHandler.exitApp();
    }
  };

  const openProtocol = () => Linking.openURL(config.PROTOCOL_URL);
  const openPrivacy = () => Linking.openURL(config.PRIVACY_URL);

  return (
    <Modal
      visible={visible}
      transparent
      animationType="fade"
      statusBarTranslucent
      onRequestClose={() => {}}
    >
      <View style={styles.overlay}>
        <View style={styles.card}>
          <Text style={styles.title}>{t('auth.privacyConsent.title')}</Text>
          <Text style={styles.subtitle}>
            {t('auth.privacyConsent.subtitle')}
          </Text>
          <ScrollView
            style={styles.scroll}
            contentContainerStyle={styles.scrollContent}
            showsVerticalScrollIndicator={false}
          >
            <Text style={styles.summary}>
              {t('auth.privacyConsent.summary')}
            </Text>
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
          <Text style={styles.rejectHint}>
            {t('auth.privacyConsent.rejectExitHint')}
          </Text>
          <View style={styles.buttons}>
            <TouchableOpacity
              style={styles.rejectBtn}
              onPress={handleReject}
              activeOpacity={0.85}
            >
              <Text style={styles.rejectBtnText}>
                {t('auth.privacyConsent.reject')}
              </Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={styles.agreeBtn}
              onPress={handleAccept}
              activeOpacity={0.85}
            >
              <Text style={styles.agreeBtnText}>
                {t('auth.privacyConsent.agree')}
              </Text>
            </TouchableOpacity>
          </View>
        </View>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  overlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'center',
    alignItems: 'center',
    padding: spacing.lg,
  },
  card: {
    width: '100%',
    maxWidth: 360,
    backgroundColor: colors.card,
    borderRadius: borderRadius.lg,
    padding: spacing.lg,
    maxHeight: '80%',
  },
  title: {
    fontSize: 20,
    fontWeight: '700',
    color: colors.text,
    textAlign: 'center',
    marginBottom: spacing.xs,
  },
  subtitle: {
    fontSize: fontSize.sm,
    color: colors.textSecondary,
    textAlign: 'center',
    marginBottom: spacing.md,
  },
  scroll: {
    maxHeight: 160,
  },
  scrollContent: {
    paddingVertical: spacing.xs,
  },
  summary: {
    fontSize: fontSize.sm,
    color: colors.textSecondary,
    lineHeight: 22,
    marginBottom: spacing.sm,
  },
  linksRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    alignItems: 'center',
  },
  link: {
    fontSize: fontSize.sm,
    color: colors.primary,
    fontWeight: '600',
  },
  and: {
    fontSize: fontSize.sm,
    color: colors.textSecondary,
    marginHorizontal: 4,
  },
  rejectHint: {
    fontSize: 12,
    color: colors.textSecondary,
    textAlign: 'center',
    marginTop: spacing.sm,
    marginBottom: spacing.md,
  },
  buttons: {
    flexDirection: 'row',
    gap: spacing.md,
  },
  rejectBtn: {
    flex: 1,
    height: 44,
    borderRadius: borderRadius.md,
    backgroundColor: colors.border,
    justifyContent: 'center',
    alignItems: 'center',
  },
  rejectBtnText: {
    fontSize: fontSize.md,
    fontWeight: '600',
    color: colors.textSecondary,
  },
  agreeBtn: {
    flex: 1,
    height: 44,
    borderRadius: borderRadius.md,
    backgroundColor: colors.primary,
    justifyContent: 'center',
    alignItems: 'center',
  },
  agreeBtnText: {
    fontSize: fontSize.md,
    fontWeight: '600',
    color: colors.card,
  },
});
