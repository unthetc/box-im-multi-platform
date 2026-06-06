export function BindEmailScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const [email, setEmail] = useState('');
  const [code, setCode] = useState('');
  const [loading, setLoading] = useState(false);

  const submit = async () => {
    if (!email.trim() || !code.trim()) {
      Toast.show(
        t('mine.bind.required', { type: t('mine.bind.emailPlaceholder') }),
        { type: 'info' },
      );
      return;
    }
    setLoading(true);
    try {
      const res = await userApi.bindEmail(email.trim(), code.trim());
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
        title={t('mine.bind.emailTitle')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.form}>
        <ThemedTextInput
          style={styles.input}
          value={email}
          onChangeText={setEmail}
          placeholder={t('mine.bind.emailPlaceholder')}
          keyboardType="email-address"
          autoCapitalize="none"
        />
        <ThemedTextInput
          style={styles.input}
          value={code}
          onChangeText={setCode}
          placeholder={t('mine.bind.emailCodePlaceholder')}
          keyboardType="number-pad"
        />
        <TouchableOpacity
          style={styles.btn}
          onPress={submit}
          disabled={loading}
        >
          <Text style={styles.btnText}>
            {loading ? t('common.submitting') : t('mine.bind.emailSubmit')}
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
