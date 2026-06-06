interface SplashScreenProps {
  statusText?: string;
}

export function SplashScreen({ statusText }: SplashScreenProps) {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const pulse = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    const animation = Animated.loop(
      Animated.sequence([
        Animated.timing(pulse, {
          toValue: 1,
          duration: 700,
          easing: Easing.inOut(Easing.ease),
          useNativeDriver: true,
        }),
        Animated.timing(pulse, {
          toValue: 0,
          duration: 700,
          easing: Easing.inOut(Easing.ease),
          useNativeDriver: true,
        }),
      ]),
    );
    animation.start();
    return () => animation.stop();
  }, [pulse]);

  const dots = useMemo(() => [0, 1, 2], []);

  return (
    <View
      style={[
        styles.container,
        { paddingTop: insets.top, paddingBottom: insets.bottom },
      ]}
    >
      <View style={styles.decorTop} />
      <View style={styles.decorBottom} />
      <View style={styles.content}>
        <View style={styles.logoPlaceholder}>
          <Text style={styles.logoText}>{t('app.name').slice(0, 1)}</Text>
        </View>
        <Text style={styles.appName}>{t('app.name')}</Text>
        <Text style={styles.slogan}>{t('app.slogan')}</Text>
        <View style={styles.dotsRow}>
          {dots.map((idx) => (
            <Animated.View
              key={idx}
              style={[
                styles.dot,
                {
                  opacity: pulse.interpolate({
                    inputRange: [0, 1],
                    outputRange: [0.3 + idx * 0.1, 0.9],
                  }),
                  transform: [
                    {
                      translateY: pulse.interpolate({
                        inputRange: [0, 1],
                        outputRange: [0, -4 - idx],
                      }),
                    },
                  ],
                },
              ]}
            />
          ))}
        </View>
        <Text style={styles.status}>
          {statusText || t('auth.login.checkingStatus')}
        </Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.auth.backgroundStart,
    justifyContent: 'center',
    alignItems: 'center',
    overflow: 'hidden',
  },
  decorTop: {
    position: 'absolute',
    width: 260,
    height: 260,
    borderRadius: 130,
    top: -90,
    right: -70,
    backgroundColor: colors.auth.primaryPurple,
    opacity: 0.22,
  },
  decorBottom: {
    position: 'absolute',
    width: 320,
    height: 320,
    borderRadius: 160,
    bottom: -150,
    left: -110,
    backgroundColor: colors.auth.primaryBlue,
    opacity: 0.18,
  },
  content: {
    alignItems: 'center',
  },
  logoPlaceholder: {
    width: 72,
    height: 72,
    borderRadius: 36,
    backgroundColor: colors.auth.primaryBlue,
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: spacing.lg,
  },
  logoText: {
    fontSize: 24,
    fontWeight: '700',
    color: colors.card,
  },
  appName: {
    fontSize: 22,
    fontWeight: '700',
    color: colors.card,
    marginBottom: spacing.xs,
  },
  slogan: {
    fontSize: fontSize.sm,
    color: colors.card,
    opacity: 0.9,
  },
  dotsRow: {
    flexDirection: 'row',
    marginTop: spacing.lg,
    gap: spacing.xs,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: colors.card,
  },
  status: {
    marginTop: spacing.sm,
    fontSize: fontSize.sm,
    color: colors.card,
    opacity: 0.75,
  },
});
