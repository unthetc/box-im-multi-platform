const SAVED_LOGIN_KEY = 'boxim_saved_login';

type Props = {
  navigation: NativeStackNavigationProp<RootStackParamList, 'Login'>;
};

export function LoginScreen({ navigation }: Props) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const [userName, setUserName] = useState('');
  const [password, setPassword] = useState('');
  const [remember, setRemember] = useState(true);
  const [agreed, setAgreed] = useState(false);
  const [passwordVisible, setPasswordVisible] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [captchaCode, setCaptchaCode] = useState('');
  const {
    captchaId,
    captchaUri,
    loading: captchaLoading,
    reloadCaptcha,
  } = useImageCaptcha();

  useEffect(() => {
    AsyncStorage.getItem(SAVED_LOGIN_KEY).then(raw => {
      if (raw) {
        try {
          const { u, p, r } = JSON.parse(raw) as {
            u?: string;
            p?: string;
            r?: boolean;
          };
          if (u) {
            setUserName(u);
          }
          if (p) {
            setPassword(p);
          }
          if (r !== undefined) {
            setRemember(r);
            if (r) {
              setAgreed(true);
            }
          }
        } catch {}
      }
    });
  }, []);

  const handleLogin = async () => {
    const u = userName.trim();
    const p = password.trim();
    if (!u || !p) {
      setError(t('auth.login.required'));
      return;
    }
    if (!agreed) {
      setError(t('auth.login.agreementRequired'));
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
      await dispatch(
        login({ userName: u, password: p, captchaId, captchaCode: verifyCode }),
      ).unwrap();
      if (remember) {
        AsyncStorage.setItem(
          SAVED_LOGIN_KEY,
          JSON.stringify({ u, p, r: true }),
        );
      } else {
        AsyncStorage.removeItem(SAVED_LOGIN_KEY);
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : t('auth.login.failed');
      setError(msg);
      Toast.show(msg, { type: 'error' });
    } finally {
      setLoading(false);
    }
  };

  const canLogin =
    userName.trim().length > 0 &&
    password.trim().length > 0 &&
    captchaCode.trim().length > 0 &&
    agreed &&
    !loading &&
    !captchaLoading;

  return (
    <KeyboardAvoidingView
      style={styles.container}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={Platform.OS === 'ios' ? 0 : 0}
    >
      <View style={styles.decorTop} />
      <View style={styles.decorBottom} />
      <ScrollView contentContainerStyle={styles.scrollContent} keyboardShouldPersistTaps="handled">
        <View style={styles.brandBox}>
          <View style={styles.logo}>
            <Text style={styles.logoText}>{t('app.name').slice(0, 1)}</Text>
          </View>
          <Text style={styles.appName}>{t('app.name')}</Text>
        </View>
        <View style={styles.formCard}>
          <Text style={styles.welcome}>{t('auth.login.welcomeBack')}</Text>
          <Text style={styles.cardSubtitle}>{t('auth.login.cardSubtitle')}</Text>
          <ThemedTextInput
            style={styles.input}
            placeholder={t('auth.login.usernamePlaceholder')}
            value={userName}
            onChangeText={setUserName}
            autoCapitalize="none"
            autoCorrect={false}
            editable={!loading}
          />
          <View style={styles.passwordWrap}>
            <ThemedTextInput
              style={[styles.input, styles.passwordInput]}
              placeholder={t('auth.login.passwordPlaceholder')}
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
          <View style={styles.linkRow}>
            <TouchableOpacity
              style={styles.rememberRow}
              onPress={() => setRemember(r => !r)}
              disabled={loading}
              activeOpacity={0.7}
            >
              <View style={[styles.checkbox, remember && styles.checkboxChecked]}>
                {remember ? (
                  <IconFont name="check" size={18} color={colors.card} />
                ) : null}
              </View>
              <Text style={styles.rememberText}>{t('auth.login.remember')}</Text>
            </TouchableOpacity>
            <TouchableOpacity
              onPress={() => navigation.navigate('ResetPassword')}
              disabled={loading}
              style={styles.linkTouch}
              activeOpacity={0.7}
            >
              <Text style={styles.link}>{t('auth.login.forgotPassword')}</Text>
            </TouchableOpacity>
          </View>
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
              <Text style={styles.agreementText}>{t('auth.register.agreePrefix')}</Text>
              <TouchableOpacity
                onPress={() => Linking.openURL(config.PROTOCOL_URL)}
                disabled={loading}
                activeOpacity={0.7}
              >
                <Text style={styles.link}>{t('auth.privacyConsent.userAgreement')}</Text>
              </TouchableOpacity>
              <Text style={[styles.rememberText, styles.linkSpacer]}>{t('auth.privacyConsent.and')}</Text>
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
            title={t('auth.login.submit')}
            onPress={handleLogin}
            disabled={!canLogin}
            loading={loading}
            style={styles.btn}
          />
          <View style={styles.registerRow}>
            <Text style={styles.rememberText}>{t('auth.login.noAccountPrefix')}</Text>
            <TouchableOpacity
              onPress={() => navigation.navigate('Register')}
              disabled={loading}
              style={styles.linkTouch}
              activeOpacity={0.7}
            >
              <Text style={styles.link}>{t('auth.login.registerNow')}</Text>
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
    width: 240,
    height: 240,
    borderRadius: 120,
    top: -80,
    right: -60,
    backgroundColor: colors.auth.primaryPurple,
    opacity: 0.2,
  },
  decorBottom: {
    position: 'absolute',
    width: 300,
    height: 300,
    borderRadius: 150,
    bottom: -130,
    left: -100,
    backgroundColor: colors.auth.primaryBlue,
    opacity: 0.2,
  },
  scrollContent: {
    flexGrow: 1,
    justifyContent: 'center',
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.xl,
  },
  brandBox: {
    alignItems: 'center',
    marginBottom: spacing.lg,
  },
  logo: {
    width: 72,
    height: 72,
    borderRadius: 36,
    backgroundColor: colors.auth.primaryBlue,
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: spacing.sm,
  },
  logoText: {
    color: colors.card,
    fontSize: 32,
    fontWeight: '700',
  },
  appName: {
    ...typography.titleLarge,
    color: colors.card,
    letterSpacing: 1.2,
  },
  formCard: {
    backgroundColor: colors.auth.cardBackground,
    borderRadius: 20,
    padding: spacing.md,
  },
  welcome: {
    fontSize: 20,
    fontWeight: '700',
    color: colors.text,
    marginBottom: spacing.xs,
  },
  cardSubtitle: {
    fontSize: 13,
    color: colors.auth.subtitle,
    marginBottom: spacing.md,
  },
  input: {
    marginBottom: spacing.sm,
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
    marginBottom: spacing.xs,
  },
  captchaInput: {
    flex: 1,
    height: 44,
    marginRight: spacing.sm,
    backgroundColor: colors.auth.inputBackground,
    borderColor: 'transparent',
  },
  captchaImgWrap: {
    width: 120,
    height: 44,
    borderRadius: borderRadius.sm,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
    backgroundColor: colors.card,
    alignItems: 'center',
    justifyContent: 'center',
  },
  captchaImage: {
    width: '100%',
    height: '100%',
    borderRadius: borderRadius.sm,
  },
  captchaReload: {
    color: colors.textSecondary,
    fontSize: 12,
  },
  captchaHint: {
    ...typography.bodySmall,
    color: colors.textSecondary,
    marginBottom: spacing.sm,
  },
  rememberRow: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  checkbox: {
    width: 20,
    height: 20,
    borderWidth: 2,
    borderColor: colors.placeholder,
    borderRadius: borderRadius.sm,
    marginRight: spacing.sm,
    justifyContent: 'center',
    alignItems: 'center',
  },
  checkboxChecked: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  rememberText: { ...typography.bodySmall, color: colors.textSecondary },
  agreementRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    marginBottom: spacing.xs,
  },
  checkboxHitArea: {
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: spacing.xs,
  },
  agreementText: {
    ...typography.bodySmall,
    color: colors.textSecondary,
  },
  agreementLinks: {
    flexDirection: 'row',
    alignItems: 'center',
    flexWrap: 'wrap',
    flex: 1,
    marginBottom: spacing.sm,
  },
  linkSpacer: { marginHorizontal: spacing.xs },
  errorText: {
    ...typography.bodySmall,
    color: colors.error,
    marginBottom: spacing.sm,
  },
  btn: { marginTop: spacing.sm, borderRadius: 12 },
  registerRow: {
    marginTop: spacing.sm,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
  },
  linkRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: spacing.sm,
  },
  linkTouch: { minHeight: 44, justifyContent: 'center' },
  link: { ...typography.bodySmall, color: colors.primary },
});
