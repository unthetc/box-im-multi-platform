const Stack = createNativeStackNavigator<RootStackParamList>();

const SPLASH_MIN_MS = 800;

export function RootNavigator() {
  const { t } = useTranslation();
  const isLoggedIn = useAppSelector(s => s.auth.isLoggedIn);
  const authChecked = useAppSelector(s => s.auth.authChecked);
  const [consentAccepted, setConsentAccepted] = useState<boolean | null>(null);
  const [splashDone, setSplashDone] = useState(false);

  useEffect(() => {
    getItem<boolean>(STORAGE_KEYS.PRIVACY_CONSENT_ACCEPTED).then(v => {
      setConsentAccepted(v === true);
    });
    const splashTimer = setTimeout(() => setSplashDone(true), SPLASH_MIN_MS);
    return () => clearTimeout(splashTimer);
  }, []);

  const ready = consentAccepted !== null && splashDone && authChecked;
  if (!ready) {
    let statusText = t('common.loading');
    if (!authChecked) {
      statusText = t('auth.login.checkingStatus');
    } else if (consentAccepted === null) {
      statusText = t('common.loading');
    }
    return <SplashScreen statusText={statusText} />;
  }

  const showConsentModal = !isLoggedIn && !consentAccepted;

  return (
    <>
      <NavigationContainer ref={navigationRef}>
        {!isLoggedIn ? (
          <Stack.Navigator screenOptions={{ headerShown: false }}>
            <Stack.Screen name="Login" component={LoginScreen} />
            <Stack.Screen name="Register" component={RegisterScreen} />
            <Stack.Screen
              name="ResetPassword"
              component={ResetPasswordScreen}
            />
          </Stack.Navigator>
        ) : (
          <Stack.Navigator screenOptions={{ headerShown: false }}>
            <Stack.Screen name="Main" component={MainTab} />
          </Stack.Navigator>
        )}
      </NavigationContainer>
      <PrivacyConsentModal
        visible={showConsentModal}
        onAccept={() => setConsentAccepted(true)}
      />
    </>
  );
}

const styles = StyleSheet.create({
  mainContainer: { flex: 1 },
});
