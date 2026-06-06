export type FormFieldWithFocusHintProps = Omit<
  TextInputProps,
  'style' | 'onFocus' | 'onBlur'
> & {
  style?: StyleProp<TextStyle>;
  containerStyle?: StyleProp<ViewStyle>;
export function FormFieldWithFocusHint({
  ruleText,
  maxLength,
  containerStyle,
  style,
  value,
  onFocus,
  onBlur,
  multiline,
  hintAlign = 'right',
  ...rest
}: FormFieldWithFocusHintProps) {
  const [focused, setFocused] = useState(false);
  const len = typeof value === 'string' ? value.length : 0;
  const showHint =
    focused && ruleText != null && maxLength != null && maxLength > 0;

  return (
    <View style={containerStyle}>
      <ThemedTextInput
        value={value}
        multiline={multiline}
        maxLength={maxLength}
        style={style}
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
      {showHint ? (
        <Text
          style={[styles.hint, hintAlign === 'left' && styles.hintLeft]}
          numberOfLines={2}
        >
          {`${ruleText} · ${len}/${maxLength}`}
        </Text>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  hint: {
    marginTop: 4,
    fontSize: fontSize.xs,
    color: colors.placeholder,
    textAlign: 'right',
  },
  hintLeft: {
    textAlign: 'left',
  },
});
