const MIN_HEIGHT = 35;

interface ThemedTextInputProps extends Omit<TextInputProps, 'style'> {
  style?: StyleProp<ViewStyle>;
export function ThemedTextInput({
  style,
  multiline,
  variant = 'default',
  onFocus,
  onBlur,
  ...rest
}: ThemedTextInputProps) {
  const [focused, setFocused] = useState(false);
  const lineStyle = multiline
    ? styles.inputMultiline
    : variant === 'plain'
      ? styles.inputPlainSingle
      : styles.inputSingleLine;
  return (
    <TextInput
      style={[
        styles.inputBase,
        lineStyle,
        variant === 'default' && styles.variantDefault,
        variant === 'search' && styles.variantSearch,
        variant === 'plain' && styles.variantPlain,
        focused && styles.inputFocused,
        style,
      ]}
      placeholderTextColor={colors.placeholder}
      multiline={multiline}
      textAlignVertical={multiline ? 'top' : 'center'}
      onFocus={e => {
        setFocused(true);
        onFocus?.(e);
      }}
      onBlur={e => {
        setFocused(false);
        onBlur?.(e);
      }}
      {...rest}
    />
  );
}

const styles = StyleSheet.create({
  inputBase: {
    minHeight: MIN_HEIGHT,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: borderRadius.md,
    paddingHorizontal: spacing.sm,
    fontSize: fontSize.md,
    ...typography.body,
    color: colors.text,
  },
  variantDefault: {
    backgroundColor: colors.input.surface,
  },
  variantSearch: {
    borderWidth: 0,
    backgroundColor: colors.background,
  },
  variantPlain: {
    borderWidth: 0,
    backgroundColor: 'transparent',
  },
  inputSingleLine: {
    height: 48,
    paddingVertical: 0,
  },
  inputPlainSingle: {
    minHeight: 32,
    paddingVertical: 0,
  },
  inputMultiline: {
    minHeight: 88,
    paddingTop: spacing.sm,
    paddingBottom: spacing.sm,
  },
  inputFocused: {
    borderColor: colors.primary,
  },
});
