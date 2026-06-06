export function AccountSecurityScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();

  const onUnregister = () => {
    ConfirmModal.show({
      title: t('mine.security.unregister'),
      message: t('mine.security.unregisterConfirm'),
      cancelText: t('common.cancel'),
      confirmText: t('mine.security.unregisterAction'),
      danger: true,
      onConfirm: () => navigation.navigate('Unregister'),
    });
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.security.title')}
        onBack={() => navigation.goBack()}
      />
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={[
          styles.scrollContent,
          { paddingBottom: 40 + insets.bottom },
        ]}
      >
        <View style={styles.section}>
          <TouchableOpacity
            style={styles.row}
            onPress={() => navigation.navigate('ChangePassword')}
          >
            <View>
              <Text style={styles.rowText}>
                {t('mine.security.changePassword')}
              </Text>
              <Text style={styles.rowHint}>
                {t('mine.security.changePasswordHint')}
              </Text>
            </View>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>

          <TouchableOpacity
            style={[styles.row, styles.rowLast]}
            onPress={onUnregister}
          >
            <View>
              <Text style={styles.rowTextDanger}>
                {t('mine.security.unregister')}
              </Text>
              <Text style={styles.rowHint}>
                {t('mine.security.unregisterHint')}
              </Text>
            </View>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
        </View>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  scrollContent: { paddingBottom: 40 },
  section: {
    backgroundColor: colors.card,
    marginTop: 12,
    borderRadius: 12,
    marginHorizontal: 16,
    overflow: 'hidden',
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingVertical: 14,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  rowLast: { borderBottomWidth: 0 },
  rowText: { fontSize: 16, color: colors.text },
  rowTextDanger: { fontSize: 16, color: colors.danger },
  rowHint: { fontSize: 12, color: colors.textSecondary, marginTop: 2 },
  arrow: { fontSize: 22, color: colors.textSecondary },
});
