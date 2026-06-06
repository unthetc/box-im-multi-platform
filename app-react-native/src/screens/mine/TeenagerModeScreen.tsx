const STORAGE_KEY = 'boxim_teenager_mode';
const PWD_KEY = 'boxim_teenager_pwd';

type Nav = NativeStackNavigationProp<MineStackParamList, 'TeenagerMode'>;

export function TeenagerModeScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  // 1=主界面、2=设置密码、3=确认密码、4=验证密码
  const [step, setStep] = useState<1 | 2 | 3 | 4>(1);
  const [enabled, setEnabled] = useState(false);
  const [storedPassword, setStoredPassword] = useState('');
  const [setPwd, setSetPwd] = useState('');
  const [confirmPwd, setConfirmPwd] = useState('');
  const [verifyPwd, setVerifyPwd] = useState('');

  useEffect(() => {
    (async () => {
      const [enabledRaw, pwd] = await Promise.all([
        AsyncStorage.getItem(STORAGE_KEY),
        AsyncStorage.getItem(PWD_KEY),
      ]);
      const isEnabled = enabledRaw === '1' && !!pwd;
      setEnabled(isEnabled);
      if (pwd) setStoredPassword(pwd);
    })();
  }, []);

  const saveState = async (value: boolean, password?: string) => {
    setEnabled(value);
    if (value) {
      await AsyncStorage.setItem(STORAGE_KEY, '1');
      if (password) {
        setStoredPassword(password);
        await AsyncStorage.setItem(PWD_KEY, password);
      }
    } else {
      await AsyncStorage.setItem(STORAGE_KEY, '0');
      setStoredPassword('');
      await AsyncStorage.removeItem(PWD_KEY);
    }
  };

  const startEnable = () => {
    setSetPwd('');
    setConfirmPwd('');
    setStep(2);
  };

  const startClose = () => {
    setVerifyPwd('');
    setStep(4);
  };

  const handleSetComplete = (code: string) => {
    if (code.length < 4) {
      Toast.show(t('mine.teenager.passwordTooShort'), { type: 'info' });
      return;
    }
    setSetPwd(code);
    setConfirmPwd('');
    setStep(3);
  };

  const handleConfirmComplete = async (code: string) => {
    setConfirmPwd(code);
    if (code !== setPwd) {
      Toast.show(t('mine.teenager.passwordMismatch'), { type: 'info' });
      setConfirmPwd('');
      return;
    }
    await saveState(true, code);
    setStep(1);
    Toast.show(t('mine.teenager.enabled'), { type: 'success' });
  };

  const handleVerifyComplete = async (code: string) => {
    setVerifyPwd(code);
    if (!storedPassword || code !== storedPassword) {
      Toast.show(t('mine.teenager.wrongPassword'), { type: 'error' });
      setVerifyPwd('');
      return;
    }
    await saveState(false);
    setStep(1);
    Toast.show(t('mine.teenager.disabled'), { type: 'success' });
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.teenager.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.content}>
        {step === 1 && !enabled ? (
          <View style={styles.stepTeenager}>
            <IconFont
              name="teenager"
              size={64}
              color={colors.primary}
              style={styles.icon}
            />
            <Text style={styles.title}>{t('mine.teenager.title')}</Text>
            <Text style={styles.tip}>{t('mine.teenager.description')}</Text>
            <TouchableOpacity
              activeOpacity={0.8}
              style={styles.primaryBtn}
              onPress={startEnable}
            >
              <Text style={styles.primaryBtnText}>{t('common.confirm')}</Text>
            </TouchableOpacity>
          </View>
        ) : null}

        {step === 1 && enabled ? (
          <View style={styles.stepTeenager}>
            <IconFont
              name="teenager"
              size={64}
              color={colors.success}
              style={styles.icon}
            />
            <Text style={styles.title}>{t('mine.teenager.enabledTitle')}</Text>
            <Text style={styles.tip}>{t('mine.teenager.enabledTip')}</Text>
            <TouchableOpacity
              activeOpacity={0.8}
              style={styles.dangerBtn}
              onPress={startClose}
            >
              <Text style={styles.dangerBtnText}>
                {t('mine.teenager.closeButton')}
              </Text>
            </TouchableOpacity>
          </View>
        ) : null}

        {step === 2 ? (
          <View style={styles.stepPassword}>
            <Text style={styles.title}>
              {t('mine.teenager.setPasswordTitle')}
            </Text>
            <Text style={styles.tip}>
              {t('mine.teenager.setPasswordDescription')}
            </Text>
            <CodeInput
              value={setPwd}
              onChange={setSetPwd}
              onComplete={handleSetComplete}
            />
          </View>
        ) : null}

        {step === 3 ? (
          <View style={styles.stepPassword}>
            <Text style={styles.title}>
              {t('mine.teenager.confirmPasswordTitle')}
            </Text>
            <Text style={styles.tip}>
              {t('mine.teenager.setPasswordDescription')}
            </Text>
            <CodeInput
              value={confirmPwd}
              onChange={setConfirmPwd}
              onComplete={handleConfirmComplete}
            />
          </View>
        ) : null}

        {step === 4 ? (
          <View style={styles.stepPassword}>
            <Text style={styles.title}>
              {t('mine.teenager.verifyPasswordTitle')}
            </Text>
            <CodeInput
              value={verifyPwd}
              onChange={setVerifyPwd}
              onComplete={handleVerifyComplete}
            />
          </View>
        ) : null}
      </View>
    </View>
  );
}

interface CodeInputProps {
  value: string;
  onChange: (v: string) => void;
  onComplete?: (v: string) => void | Promise<void>;
}

function CodeInput({ value, onChange, onComplete }: CodeInputProps) {
  const inputRef = useRef<TextInput | null>(null);

  useEffect(() => {
    inputRef.current?.focus();
  }, []);

  const handleChange = (text: string) => {
    const v = text.replace(/\D/g, '').slice(0, 4);
    onChange(v);
    if (v.length === 4 && onComplete) {
      void onComplete(v);
    }
  };

  return (
    <TouchableOpacity
      activeOpacity={1}
      style={styles.codeInputWrapper}
      onPress={() => inputRef.current?.focus()}
    >
      <TextInput
        ref={inputRef}
        value={value}
        onChangeText={handleChange}
        keyboardType="number-pad"
        maxLength={4}
        secureTextEntry
        caretHidden
        style={styles.hiddenInput}
      />
      <View style={styles.codeRow}>
        {Array.from({ length: 4 }).map((_, index) => {
          const filled = value.length > index;
          const isActive = index === value.length && !filled;
          return (
            // line react/no-array-index-key
            <View key={index} style={[styles.codeBox, isActive && styles.codeBoxActive]}>
              <Text style={styles.codeDot}>{filled ? '●' : ''}</Text>
            </View>
          );
        })}
      </View>
    </TouchableOpacity>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  content: {
    flex: 1,
    paddingHorizontal: spacing.lg,
  },
  stepTeenager: {
    flex: 1,
    alignItems: 'center',
    marginTop: spacing.xxl,
  },
  icon: {
    marginBottom: spacing.xl,
  },
  title: {
    fontSize: fontSize.xl,
    fontWeight: '600',
    color: colors.text,
    marginBottom: spacing.md,
    textAlign: 'center',
  },
  tip: {
    fontSize: fontSize.md,
    color: colors.textSecondary,
    textAlign: 'center',
    marginHorizontal: spacing.lg,
    marginBottom: spacing.xxl,
  },
  primaryBtn: {
    width: '100%',
    height: 48,
    borderRadius: borderRadius.lg,
    backgroundColor: colors.primary,
    justifyContent: 'center',
    alignItems: 'center',
  },
  primaryBtnText: {
    fontSize: fontSize.md,
    color: colors.card,
    fontWeight: '500',
  },
  dangerBtn: {
    width: '100%',
    height: 48,
    borderRadius: borderRadius.lg,
    backgroundColor: colors.dangerLight ?? '#FFEBEE',
    justifyContent: 'center',
    alignItems: 'center',
  },
  dangerBtnText: {
    fontSize: fontSize.md,
    color: colors.danger ?? '#F44336',
    fontWeight: '500',
  },
  stepPassword: {
    marginTop: spacing.xxl,
    alignItems: 'center',
    paddingHorizontal: spacing.lg,
  },
  codeInputWrapper: {
    marginTop: spacing.xxl,
  },
  hiddenInput: {
    position: 'absolute',
    opacity: 0,
    width: 0,
    height: 0,
  },
  codeRow: {
    flexDirection: 'row',
    justifyContent: 'center',
  },
  codeBox: {
    width: 52,
    height: 52,
    borderRadius: borderRadius.md,
    backgroundColor: colors.card,
    borderWidth: 1,
    borderColor: 'transparent',
    alignItems: 'center',
    justifyContent: 'center',
    marginHorizontal: spacing.sm,
  },
  codeBoxActive: {
    borderColor: colors.primary,
  },
  codeDot: {
    fontSize: fontSize.xl,
    color: colors.text,
  },
});
