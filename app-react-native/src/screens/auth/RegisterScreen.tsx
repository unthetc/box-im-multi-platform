export function RegisterScreen({ navigation }: Props) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const [userName, setUserName] = useState('');
  const [nickName, setNickName] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [agreed, setAgreed] = useState(false);
  const [passwordVisible, setPasswordVisible] = useState(false);
  const [confirmPasswordVisible, setConfirmPasswordVisible] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [captchaCode, setCaptchaCode] = useState('');
  const {
    captchaId,
    captchaUri,
    loading: captchaLoading,
    reloadCaptcha,
  } = useImageCaptcha();

  const handleRegister = async () => {
    const u = userName.trim();
    const p = password.trim();
    const cp = confirmPassword.trim();
    const n = nickName.trim();
    if (!u || !n || !p) {
      setError(t('auth.register.required'));
      return;
    }
    if (!validateUserName(u)) {
      setError(t('auth.register.usernameInvalid'));
      return;
    }
    if (
      !isWithinTrimmedRange(
        n,
        INPUT_LIMITS.nickNameMin,
        INPUT_LIMITS.nickNameMax,
      )
    ) {
      setError(t('auth.register.nicknameInvalid'));
      return;
    }
    if (p !== cp) {
      setError(t('auth.register.passwordMismatch'));
      return;
    }
    if (!agreed) {
      setError(t('auth.register.agreementRequired'));
      return;
    }
    const verifyCode = captchaCode.trim();
    if (!captchaId || !verifyCode) {
      const msg = t('auth.captcha.required');
      setError(msg);
      Toast.show(msg, { type: 'info' });
      return;
    }
    setError(null);
    setLoading(true);
    try {
      const verifyRes = await authApi.verifyCaptchaImageCode({
        id: captchaId,
        code: verifyCode,
      });
      if (verifyRes.code !== 200 || verifyRes.data !== true) {
        const msg = verifyRes.message || t('auth.captcha.invalid');
        setError(msg);
        Toast.show(msg, { type: 'error' });
        setCaptchaCode('');
        await reloadCaptcha();
        return;
      }
      const loginInfo = await authApi.register({
        userName: u,
        nickName: n,
        mode: 'username',
        password: p,
        confirmPassword: cp,
        captchaId,
        captchaCode: verifyCode,
      });
      await dispatch(completeLogin(loginInfo)).unwrap();
    } catch (e) {
      const msg = e instanceof Error ? e.message : t('auth.register.failed');
      setError(msg);
      Toast.show(msg, { type: 'error' });
    } finally {
      setLoading(false);
    }
  };

  const canRegister =
    userName.trim().length > 0 &&
    nickName.trim().length > 0 &&
    password.trim().length > 0 &&
    confirmPassword.trim().length > 0 &&
    captchaCode.trim().length > 0 &&
    agreed &&
    !loading &&
    !captchaLoading;

  return (
    <KeyboardAvoidingView
      style={styles.container}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
    >
      <View style={styles.decorTop} />
      <View style={styles.decorBottom} />
      <ScrollView contentContainerStyle={styles.scrollContent} keyboardShouldPersistTaps="handled">
        <View style={styles.brandBox}>
          <View style={styles.logo}>
            <Text style={styles.logoText}>{t('app.name').slice(0, 1)}</Text>
          </View>
          <Text style={styles.pageTitle}>{t('auth.register.title')}</Text>
        </View>
        <View style={styles.formCard}>
          <ThemedTextInput
            style={styles.input}
            placeholder={t('auth.register.usernamePlaceholder')}
            value={userName}
            onChangeText={setUserName}
            autoCapitalize="none"
            autoCorrect={false}
            maxLength={INPUT_LIMITS.userNameMax}
            editable={!loading}
          />
          <Text style={styles.counterText}>
            {userName.length}/{INPUT_LIMITS.userNameMax}
          </Text>
          <ThemedTextInput
            style={styles.input}
            placeholder={t('auth.register.nicknamePlaceholder')}
            value={nickName}
            onChangeText={setNickName}
            maxLength={INPUT_LIMITS.nickNameMax}
            editable={!loading}
          />
          <Text style={styles.counterText}>
            {nickName.length}/{INPUT_LIMITS.nickNameMax}
          </Text>
          <View style={styles.passwordWrap}>
            <ThemedTextInput
              style={[styles.input, styles.passwordInput]}
              placeholder={t('auth.register.passwordPlaceholder')}
              value={password}
              onChangeText={setPassword}
              secureTextEntry={!passwordVisible}
              editable={!loading}
            />
            <TouchableOpacity
              style={styles.eyeButton}
              onPress={() => setPasswordVisible(v => !v)}
              disabled={loading}
            >
              <IconFont
                name={passwordVisible ? 'eye-off-outline' : 'eye-outline'}
                size={20}
                color={colors.textSecondary}
              />
            </TouchableOpacity>
          </View>
          <View style={styles.passwordWrap}>
            <ThemedTextInput
              style={[styles.input, styles.passwordInput]}
              placeholder={t('auth.register.confirmPasswordPlaceholder')}
              value={confirmPassword}
              onChangeText={setConfirmPassword}
              secureTextEntry={!confirmPasswordVisible}
              editable={!loading}
            />
            <TouchableOpacity
              style={styles.eyeButton}
              onPress={() => setConfirmPasswordVisible(v => !v)}
              disabled={loading}
            >
              <IconFont
                name={confirmPasswordVisible ? 'eye-off-outline' : 'eye-outline'}
                size={20}
                color={colors.textSecondary}
              />
            </TouchableOpacity>
          </View>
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
          <View style={styles.agreementRow}>
            <TouchableOpacity
              style={styles.checkboxHitArea}
              onPress={() => setAgreed(v => !v)}
              disabled={loading}
              activeOpacity={0.7}
            >
              <View style={[styles.checkbox, agreed && styles.checkboxChecked]}>
                {agreed ? (
                  <IconFont name="check" size={18} color={colors.card} />
                ) : null}
              </View>
            </TouchableOpacity>
            <View style={styles.agreementLinks}>
              <Text style={styles.tipText}>{t('auth.register.agreePrefix')}</Text>
              <TouchableOpacity
                onPress={() => Linking.openURL(config.PROTOCOL_URL)}
                disabled={loading}
                activeOpacity={0.7}
              >
                <Text style={styles.link}>{t('auth.privacyConsent.userAgreement')}</Text>
              </TouchableOpacity>
              <Text style={styles.tipText}>{t('auth.privacyConsent.and')}</Text>
              <TouchableOpacity
                onPress={() => Linking.openURL(config.PRIVACY_URL)}
                disabled={loading}
                activeOpacity={0.7}
              >
                <Text style={styles.link}>{t('auth.privacyConsent.privacyPolicy')}</Text>
              </TouchableOpacity>
            </View>
          </View>
          {error ? <Text style={styles.errorText}>{error}</Text> : null}
          <PrimaryButton
            title={t('auth.register.submit')}
            onPress={handleRegister}
            disabled={!canRegister}
            loading={loading}
            style={styles.btn}
          />
          <View style={styles.loginRow}>
            <Text style={styles.tipText}>{t('auth.register.hasAccountPrefix')}</Text>
            <TouchableOpacity
              style={styles.linkWrap}
              onPress={() => navigation.goBack()}
              disabled={loading}
            >
              <Text style={styles.link}>{t('auth.register.loginNow')}</Text>
            </TouchableOpacity>
          </View>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.auth.backgroundStart,
  },
  decorTop: {
    position: 'absolute',
    width: 260,
    height: 260,
    borderRadius: 130,
    top: -90,
    right: -70,
    backgroundColor: colors.auth.primaryPurple,
    opacity: 0.2,
  },
  decorBottom: {
    position: 'absolute',
    width: 320,
    height: 320,
    borderRadius: 160,
    bottom: -150,
    left: -110,
    backgroundColor: colors.auth.primaryBlue,
    opacity: 0.2,
  },
  scrollContent: {
    flexGrow: 1,
    justifyContent: 'center',
    paddingHorizontal: 16,
    paddingVertical: 24,
  },
  brandBox: {
    alignItems: 'center',
    marginBottom: 16,
  },
  logo: {
    width: 56,
    height: 56,
    borderRadius: 28,
    backgroundColor: colors.auth.primaryBlue,
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 8,
  },
  logoText: {
    color: colors.card,
    fontSize: 24,
    fontWeight: '700',
  },
  pageTitle: {
    fontSize: 20,
    fontWeight: '700',
    color: colors.card,
  },
  formCard: {
    backgroundColor: colors.auth.cardBackground,
    borderRadius: 20,
    padding: 16,
  },
  input: {
    marginBottom: 12,
    backgroundColor: colors.auth.inputBackground,
    borderColor: 'transparent',
  },
  passwordWrap: {
    position: 'relative',
  },
  passwordInput: {
    paddingRight: 42,
  },
  eyeButton: {
    position: 'absolute',
    right: 10,
    top: 12,
  },
  captchaRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 8,
  },
  captchaInput: {
    flex: 1,
    height: 44,
    marginRight: 10,
    backgroundColor: colors.auth.inputBackground,
    borderColor: 'transparent',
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
  counterText: {
    marginTop: -6,
    marginBottom: 10,
    textAlign: 'right',
    color: colors.textSecondary,
    fontSize: 12,
  },
  agreementRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    marginBottom: 12,
  },
  checkboxHitArea: {
    marginRight: 8,
    marginTop: 1,
  },
  checkbox: {
    width: 20,
    height: 20,
    borderWidth: 2,
    borderColor: colors.placeholder,
    borderRadius: 4,
    justifyContent: 'center',
    alignItems: 'center',
  },
  checkboxChecked: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  agreementLinks: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    alignItems: 'center',
    flex: 1,
  },
  tipText: {
    color: colors.textSecondary,
    fontSize: 12,
  },
  errorText: { color: colors.error, fontSize: 14, marginBottom: 8 },
  btn: { marginTop: 8, borderRadius: 12 },
  loginRow: {
    marginTop: 12,
    alignItems: 'center',
    flexDirection: 'row',
    justifyContent: 'center',
  },
  linkWrap: { alignItems: 'center' },
  link: { color: colors.primary, fontSize: 14 },
});
