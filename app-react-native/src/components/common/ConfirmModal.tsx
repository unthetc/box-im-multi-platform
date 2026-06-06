export interface ConfirmConfig {
  title: string;
  message?: string;
  cancelText?: string;
  confirmText?: string;
  onCancel?: () => void;
  onConfirm: () => void;
interface ConfirmModalRef {
  show: (config: ConfirmConfig) => void;
  hide: () => void;
}

const confirmRef = { current: null as ConfirmModalRef | null };

export function getConfirmModalRef() {
  return confirmRef;
}

export function ConfirmModalContainer() {
  const { t } = useTranslation();
  const [visible, setVisible] = useState(false);
  const [config, setConfig] = useState<ConfirmConfig | null>(null);
  const setStateRef = useRef({ setVisible, setConfig });
  setStateRef.current = { setVisible, setConfig };

  useEffect(() => {
    confirmRef.current = {
      show: c => {
        setStateRef.current.setConfig(c);
        setStateRef.current.setVisible(true);
      },
      hide: () => setStateRef.current.setVisible(false),
    };
    return () => {
      confirmRef.current = null;
    };
  }, []);

  const handleCancel = () => {
    config?.onCancel?.();
    setVisible(false);
  };

  const handleConfirm = () => {
    config?.onConfirm?.();
    setVisible(false);
  };

  if (!config) return null;

  const cancelText = config.cancelText ?? t('common.cancel');
  const confirmText = config.confirmText ?? t('common.confirm');
  const isDanger = config.danger === true;

  return (
    <Modal
      visible={visible}
      transparent
      animationType="fade"
      onRequestClose={handleCancel}
    >
      <Pressable style={styles.overlay} onPress={handleCancel}>
        <Pressable
          style={[styles.card, shadows.modal]}
          onPress={e => e.stopPropagation()}
        >
          <Text style={styles.title} numberOfLines={1}>
            {config.title}
          </Text>
          {config.message != null && config.message !== '' ? (
            <Text style={styles.message} numberOfLines={5}>
              {config.message}
            </Text>
          ) : null}
          <View style={styles.buttons}>
            <TouchableOpacity
              style={[styles.btn, styles.cancelBtn]}
              onPress={handleCancel}
              activeOpacity={0.7}
            >
              <Text style={styles.cancelBtnText}>{cancelText}</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[
                styles.btn,
                styles.confirmBtn,
                isDanger && styles.confirmBtnDanger,
              ]}
              onPress={handleConfirm}
              activeOpacity={0.7}
            >
              <Text
                style={[
                  styles.confirmBtnText,
                  isDanger && styles.confirmBtnTextDanger,
                ]}
              >
                {confirmText}
              </Text>
            </TouchableOpacity>
          </View>
        </Pressable>
      </Pressable>
    </Modal>
  );
}

const styles = StyleSheet.create({
  overlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'center',
    alignItems: 'center',
    padding: spacing.lg,
  },
  card: {
    width: '100%',
    maxWidth: 320,
    backgroundColor: colors.card,
    borderRadius: borderRadius.lg,
    padding: spacing.lg,
  },
  title: {
    ...typography.title,
    fontSize: 18,
    color: colors.text,
    textAlign: 'center',
    marginBottom: spacing.sm,
  },
  message: {
    ...typography.bodySmall,
    color: colors.textSecondary,
    textAlign: 'center',
    marginBottom: spacing.lg,
  },
  buttons: {
    flexDirection: 'row',
    gap: spacing.md,
  },
  btn: {
    flex: 1,
    height: 44,
    borderRadius: borderRadius.md,
    justifyContent: 'center',
    alignItems: 'center',
  },
  cancelBtn: {
    backgroundColor: colors.border,
  },
  cancelBtnText: {
    ...typography.button,
    color: colors.textSecondary,
  },
  confirmBtn: {
    backgroundColor: colors.primary,
  },
  confirmBtnDanger: {
    backgroundColor: colors.danger,
  },
  confirmBtnText: {
    ...typography.button,
    color: colors.card,
  },
  confirmBtnTextDanger: {
    color: colors.card,
  },
});

export const ConfirmModal = { */  show: (config: ConfirmConfig) => confirmRef.current?.show(config),
  hide: () => confirmRef.current?.hide(),
};
