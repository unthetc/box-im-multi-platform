export function ChangePasswordScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const [oldPwd, setOldPwd] = useState('');
  const [newPwd, setNewPwd] = useState('');
  const [confirmPwd, setConfirmPwd] = useState('');
  const [loading, setLoading] = useState(false);

  const submit = async () => {
    if (!oldPwd.trim() || !newPwd.trim()) {
      Toast.show(t('mine.password.required'), { type: 'info' });
      return;
    }
    if (newPwd !== confirmPwd) {
      Toast.show(t('mine.password.mismatch'), { type: 'info' });
      return;
    }
    setLoading(true);
    try {
      const res = await userApi.modifyPwd(oldPwd, newPwd);
      if (res.code === 200) {
        Toast.show(t('mine.password.success'), { type: 'success' });
        navigation.goBack();
      } else {
        Toast.show(res.message ?? t('mine.password.failed'), { type: 'error' });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('mine.password.failed'), {
        type: 'error',
      });
    } finally {
      setLoading(false);
    }
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.password.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.form}>
        <ThemedTextInput
          style={styles.input}
          value={oldPwd}
          onChangeText={setOldPwd}
          placeholder={t('mine.password.oldPlaceholder')}
          secureTextEntry
        />
        <ThemedTextInput
          style={styles.input}
          value={newPwd}
          onChangeText={setNewPwd}
          placeholder={t('mine.password.newPlaceholder')}
          secureTextEntry
        />
        <ThemedTextInput
          style={styles.input}
          value={confirmPwd}
          onChangeText={setConfirmPwd}
          placeholder={t('mine.password.confirmPlaceholder')}
          secureTextEntry
        />
        <TouchableOpacity
          style={styles.btn}
          onPress={submit}
          disabled={loading}
        >
          <Text style={styles.btnText}>
            {loading
              ? t('mine.password.submitting')
              : t('mine.password.submit')}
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
