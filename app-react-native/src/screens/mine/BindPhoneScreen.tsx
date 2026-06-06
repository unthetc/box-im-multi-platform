export function BindPhoneScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const [phone, setPhone] = useState('');
  const [code, setCode] = useState('');
  const [loading, setLoading] = useState(false);

  const submit = async () => {
    if (!phone.trim() || !code.trim()) {
      Toast.show(
        t('mine.bind.required', { type: t('mine.bind.phonePlaceholder') }),
        { type: 'info' },
      );
      return;
    }
    setLoading(true);
    try {
      const res = await userApi.bindPhone(phone.trim(), code.trim());
      if (res.code === 200) {
        Toast.show(t('mine.bind.success'), { type: 'success' });
        navigation.goBack();
      } else {
        Toast.show(res.message ?? t('mine.bind.failed'), { type: 'error' });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('mine.bind.failed'), {
        type: 'error',
      });
    } finally {
      setLoading(false);
    }
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.bind.phoneTitle')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.form}>
        <ThemedTextInput
          style={styles.input}
          value={phone}
          onChangeText={setPhone}
          placeholder={t('mine.bind.phonePlaceholder')}
          keyboardType="phone-pad"
        />
        <ThemedTextInput
          style={styles.input}
          value={code}
          onChangeText={setCode}
          placeholder={t('mine.bind.phoneCodePlaceholder')}
          keyboardType="number-pad"
        />
        <TouchableOpacity
          style={styles.btn}
          onPress={submit}
          disabled={loading}
        >
          <Text style={styles.btnText}>
            {loading ? t('common.submitting') : t('mine.bind.phoneSubmit')}
          </Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  form: { padding: 16 },
  input: { marginBottom: 12 },
  btn: {
    marginTop: 8,
    height: 48,
    backgroundColor: colors.primary,
    borderRadius: 8,
    justifyContent: 'center',
    alignItems: 'center',
  },
  btnText: { color: colors.card, fontSize: 16 },
});
