export function UnregisterScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const dispatch = useAppDispatch();
  const [loading, setLoading] = useState(false);

  const doUnregister = () => {
    ConfirmModal.show({
      title: t('mine.unregister.title'),
      message: t('mine.unregister.confirm'),
      cancelText: t('common.cancel'),
      confirmText: t('common.confirm'),
      danger: true,
      onConfirm: async () => {
        setLoading(true);
        try {
          const res = await userApi.unregister();
          if (res.code === 200) {
            await dispatch(logout()).unwrap();
          } else {
            Toast.show(res.message ?? t('mine.unregister.failed'), {
              type: 'error',
            });
          }
        } catch (e) {
          Toast.show(
            e instanceof Error ? e.message : t('mine.unregister.failed'),
            { type: 'error' },
          );
        } finally {
          setLoading(false);
        }
      },
    });
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.unregister.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.content}>
        <Text style={styles.warn}>{t('mine.unregister.warning')}</Text>
        <TouchableOpacity
          style={styles.btn}
          onPress={doUnregister}
          disabled={loading}
        >
          <Text style={styles.btnText}>
            {loading
              ? t('mine.unregister.processing')
              : t('mine.unregister.submit')}
          </Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  content: { padding: 24 },
  warn: { fontSize: 14, color: colors.textSecondary, lineHeight: 22 },
  btn: {
    marginTop: 24,
    height: 48,
    backgroundColor: colors.danger,
    borderRadius: 8,
    justifyContent: 'center',
    alignItems: 'center',
  },
  btnText: { color: colors.card, fontSize: 16 },
});
