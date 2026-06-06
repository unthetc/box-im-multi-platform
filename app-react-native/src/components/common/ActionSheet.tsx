const MIN_ROW_HEIGHT = 44;

export interface ActionSheetOption {
  label: string;
  onPress: () => void;
  destructive?: boolean;
interface ActionSheetProps {
  visible: boolean;
  title?: string;
  options: ActionSheetOption[];
  onCancel: () => void;
  cancelLabel?: string;
}

export function ActionSheet({
  visible,
  title,
  options,
  onCancel,
  cancelLabel,
}: ActionSheetProps) {
  const insets = useSafeAreaInsets();
  const { t } = useTranslation();
  const resolvedCancel = cancelLabel ?? t('common.cancel');

  if (!visible) {
    return null;
  }

  return (
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onCancel}>
      <Pressable style={styles.overlay} onPress={onCancel}>
        <Pressable style={styles.sheet} onPress={(e) => e.stopPropagation()}>
          {title != null && title !== '' ? (
            <View style={styles.titleWrap}>
              <Text style={styles.titleText} numberOfLines={1}>{title}</Text>
            </View>
          ) : null}
          {options.map((opt, i) => (
            <TouchableOpacity
              key={i}
              style={[styles.optionRow, opt.destructive && styles.optionDestructive]}
              onPress={() => {
                onCancel();
                opt.onPress();
              }}
              activeOpacity={0.7}
            >
              <Text style={[styles.optionText, opt.destructive && styles.optionTextDestructive]} numberOfLines={1}>
                {opt.label}
              </Text>
            </TouchableOpacity>
          ))}
          <View style={styles.cancelGap} />
          <TouchableOpacity
            style={[styles.cancelRow, { paddingBottom: insets.bottom + spacing.md }]}
            onPress={onCancel}
            activeOpacity={0.7}
          >
            <Text style={styles.cancelText}>{resolvedCancel}</Text>
          </TouchableOpacity>
        </Pressable>
      </Pressable>
    </Modal>
  );
}

const styles = StyleSheet.create({
  overlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'flex-end',
  },
  sheet: {
    backgroundColor: colors.card,
    borderTopLeftRadius: borderRadius.lg,
    borderTopRightRadius: borderRadius.lg,
    paddingHorizontal: spacing.md,
    ...shadows.modal,
  },
  titleWrap: {
    minHeight: MIN_ROW_HEIGHT,
    justifyContent: 'center',
    alignItems: 'center',
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  titleText: {
    ...typography.bodySmall,
    color: colors.textSecondary,
  },
  optionRow: {
    minHeight: MIN_ROW_HEIGHT,
    justifyContent: 'center',
    alignItems: 'center',
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  optionDestructive: {},
  optionText: {
    ...typography.body,
    color: colors.primary,
  },
  optionTextDestructive: {
    color: colors.danger,
  },
  cancelGap: {
    height: spacing.sm,
  },
  cancelRow: {
    minHeight: MIN_ROW_HEIGHT,
    justifyContent: 'center',
    alignItems: 'center',
    borderRadius: borderRadius.md,
    backgroundColor: colors.border,
  },
  cancelText: {
    ...typography.body,
    color: colors.textSecondary,
  },
});
