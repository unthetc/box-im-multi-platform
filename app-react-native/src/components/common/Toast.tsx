export type ToastType = 'success' | 'error' | 'info';

interface ToastState {
  visible: boolean;
  message: string;
  type: ToastType;
}

const TOAST_DURATION = 2500;

const typeStyles: Record<ToastType, { bg: string; text: string }> = {
  success: { bg: '#2e7d32', text: colors.card },
  error: { bg: colors.error, text: colors.card },
  info: { bg: colors.textSecondary, text: colors.card },
};

interface ToastContainerRef {
  show: (message: string, options?: { type?: ToastType }) => void;
  hide: () => void;
}

const toastRef = { current: null as ToastContainerRef | null };

export function getToastRef() {
  return toastRef;
}

export function ToastContainer() {
  const insets = useSafeAreaInsets();
  const [state, setState] = useState<ToastState>({ visible: false, message: '', type: 'info' });
  const setStateRef = useRef(setState);
  setStateRef.current = setState;
  const opacity = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    toastRef.current = {
      show: (message, options) => {
        setStateRef.current({ visible: true, message, type: options?.type ?? 'info' });
      },
      hide: () => setStateRef.current((s) => ({ ...s, visible: false })),
    };
    return () => {
      toastRef.current = null;
    };
  }, []);

  useEffect(() => {
    if (!state.visible) return;
    Animated.timing(opacity, { toValue: 1, duration: 200, useNativeDriver: true }).start();
    const t = setTimeout(() => {
      Animated.timing(opacity, { toValue: 0, duration: 150, useNativeDriver: true }).start(() => {
        setState((s) => ({ ...s, visible: false }));
      });
    }, TOAST_DURATION);
    return () => clearTimeout(t);
  }, [state.visible, state.message]);

  if (!state.visible) return null;

  const style = typeStyles[state.type];
  return (
    <Animated.View
      style={[
        styles.wrap,
        { top: insets.top + spacing.sm, opacity, backgroundColor: style.bg },
      ]}
    >
      <Text style={[styles.text, { color: style.text }]} numberOfLines={3}>
        {state.message}
      </Text>
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  wrap: {
    position: 'absolute',
    left: spacing.lg,
    right: spacing.lg,
    paddingVertical: spacing.sm,
    paddingHorizontal: spacing.md,
    borderRadius: borderRadius.md,
    zIndex: 9999,
    alignSelf: 'center',
  },
  text: {
    fontSize: fontSize.sm,
    textAlign: 'center',
  },
});

export const Toast = { */  show: (message: string, options?: { type?: ToastType }) => {
    toastRef.current?.show(message, options);
  },
  hide: () => toastRef.current?.hide(),
};
