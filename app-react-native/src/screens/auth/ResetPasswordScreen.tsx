export function ResetPasswordScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const [email, setEmail] = useState('');
  const [code, setCode] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [captchaCode, setCaptchaCode] = useState('');
  const [codeLock, setCodeLock] = useState(0);
  const [loading, setLoading] = useState(false);
  const {
    captchaId,
    captchaUri,
    loading: captchaLoading,
    reloadCaptcha,
  } = useImageCaptcha();

  const sendCode = async () => {
    if (!email.trim()) {
      Toast.show(t('auth.reset.emailRequired'), { type: 'info' });
      return;
    }
    const cc = captchaCode.trim();
    if (!captchaId || !cc) {
      Toast.show(t('auth.captcha.required'), { type: 'info' });
      return;
    }
    try {
      const verifyRes = await authApi.verifyCaptchaImageCode({
        id: captchaId,
        code: cc,
      });
      if (verifyRes.code !== 200 || verifyRes.data !== true) {
        Toast.show(
          verifyRes.message || t('auth.captcha.invalid'),
          { type: 'error' },
        );
        setCaptchaCode('');
        await reloadCaptcha();
        return;
      }
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('auth.captcha.invalid'),
        { type: 'error' },
      );
      return;
    }

    setCodeLock(60);
    const timer = setInterval(() => {
      setCodeLock(n => {
        if (n <= 1) {
          clearInterval(timer);
        }
        return n - 1;
      });
    }, 1000);
    try {
      await sendMailCode(email.trim(), {
        id: captchaId,
        code: cc,
      });
      Toast.show(t('auth.reset.codeSentToEmail'), { type: 'success' });
    } catch (e) {
      clearInterval(timer);
      setCodeLock(0);
      Toast.show(e instanceof Error ? e.message : t('auth.reset.sendFailed'), {
        type: 'error',
      });
    }
  };

  const submit = async () => {
    const p = password.trim();
    const cp = confirmPassword.trim();
    if (!code.trim()) {
      Toast.show(t('auth.reset.codeRequired'), { type: 'info' });
      return;
    }
    if (!p) {
      Toast.show(t('auth.reset.passwordRequired'), { type: 'info' });
      return;
    }
    if (p !== cp) {
      Toast.show(t('auth.reset.passwordMismatch'), { type: 'info' });
      return;
    }
    setLoading(true);
    try {
      await authApi.resetPwd({
        mode: 'email',
        email: email.trim(),
        code: code.trim(),
        password: p,
        confirmPassword: cp,
      });
      Toast.show(t('auth.reset.success'), { type: 'success' });
      navigation.navigate('Login');
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('auth.reset.failed'), {
        type: 'error',
      });
    } finally {
      setLoading(false);
    }
  };

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
    >
      <NavHeader
        title={t('auth.reset.title')}
        onBack={() => navigation.goBack()}
      />
      <ScrollView
        contentContainerStyle={styles.scroll}
        keyboardShouldPersistTaps="handled"
      >
        <View style={styles.form}>
          <ThemedTextInput
            style={styles.input}
            placeholder={t('auth.reset.emailPlaceholder')}
            value={email}
            onChangeText={setEmail}
            keyboardType="email-address"
            autoCapitalize="none"
          />
          <View style={styles.captchaRow}>
            <ThemedTextInput
              style={styles.captchaInput}
              value={captchaCode}
              onChangeText={setCaptchaCode}
              placeholder={t('auth.captcha.placeholder')}
              autoCapitalize="none"
              autoCorrect={false}
              maxLength={8}
              editable={!loading && !captchaLoading}
            />
            <TouchableOpacity
              style={styles.captchaImgWrap}
              activeOpacity={0.8}
              onPress={() => {
                if (!loading && !captchaLoading) void reloadCaptcha();
              }}
              disabled={loading || captchaLoading}
            >
              {captchaUri ? (
                <Image
                  source={{ uri: captchaUri }}
                  style={styles.captchaImage}
                  resizeMode="contain"
                />
              ) : (
                <Text style={styles.captchaReload}>
                  {captchaLoading ? t('common.loading') : t('common.retry')}
                </Text>
              )}
            </TouchableOpacity>
          </View>
          <Text style={styles.captchaHint}>{t('auth.captcha.hint')}</Text>
          <View style={styles.codeRow}>
            <ThemedTextInput
              style={[styles.input, styles.codeInput]}
              placeholder={t('auth.reset.codePlaceholder')}
              value={code}
              onChangeText={setCode}
              keyboardType="number-pad"
            />
            <TouchableOpacity
              style={[styles.codeBtn, codeLock > 0 && styles.codeBtnDisabled]}
              onPress={() => void sendCode()}
              disabled={codeLock > 0}
            >
              <Text style={styles.codeBtnText}>
                {codeLock > 0
                  ? t('auth.reset.codeLock', { seconds: codeLock })
                  : t('auth.reset.getCode')}
              </Text>
            </TouchableOpacity>
          </View>
          <ThemedTextInput
            style={styles.input}
            placeholder={t('auth.reset.newPasswordPlaceholder')}
            value={password}
            onChangeText={setPassword}
            secureTextEntry
          />
          <ThemedTextInput
            style={styles.input}
            placeholder={t('auth.reset.confirmPasswordPlaceholder')}
            value={confirmPassword}
            onChangeText={setConfirmPassword}
            secureTextEntry
          />
          <TouchableOpacity
            style={[styles.btn, loading && styles.btnDisabled]}
            onPress={() => void submit()}
            disabled={loading}
          >
            <Text style={styles.btnText}>{t('auth.reset.submit')}</Text>
          </TouchableOpacity>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { paddingBottom: 24 },
  form: { padding: 16 },
  input: { marginBottom: 12 },
  captchaRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 6,
  },
  captchaInput: {
    flex: 1,
    height: 44,
    marginRight: 10,
  },
  captchaImgWrap: {
    width: 120,
    height: 44,
    borderRadius: 8,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
    backgroundColor: colors.card,
    alignItems: 'center',
    justifyContent: 'center',
  },
  captchaImage: {
    width: '100%',
    height: '100%',
    borderRadius: 8,
  },
  captchaReload: {
    color: colors.textSecondary,
    fontSize: 12,
  },
  captchaHint: {
    color: colors.textSecondary,
    fontSize: 12,
    marginBottom: 12,
  },
  codeRow: { flexDirection: 'row', marginBottom: 12 },
  codeInput: { flex: 1, marginRight: 8, marginBottom: 0 },
  codeBtn: {
    justifyContent: 'center',
    paddingHorizontal: 16,
    backgroundColor: colors.primary,
    borderRadius: 8,
  },
  codeBtnDisabled: { backgroundColor: colors.border },
  codeBtnText: { color: colors.card, fontSize: 14 },
  btn: {
    height: 48,
    borderRadius: 8,
    backgroundColor: colors.primary,
    justifyContent: 'center',
    alignItems: 'center',
    marginTop: 16,
  },
  btnDisabled: { opacity: 0.7 },
  btnText: { color: colors.card, fontSize: 16, fontWeight: '600' },
});
