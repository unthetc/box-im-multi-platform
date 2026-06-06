const MIN_ROW_HEIGHT = 44;

interface ListItemProps {
  title: string;
  subtitle?: string;
  onPress?: () => void;
  style?: ViewStyle;
}

export function ListItem({ title, subtitle, onPress, style }: ListItemProps) {
  const content = (
    <View style={[styles.wrap, shadows.card, style]}>
      <Text style={styles.title}>{title}</Text>
      {subtitle != null && <Text style={styles.subtitle} numberOfLines={1}>{subtitle}</Text>}
    </View>
  );
  if (onPress) {
    return <TouchableOpacity onPress={onPress} activeOpacity={0.7}>{content}</TouchableOpacity>;
  }
  return content;
}

const styles = StyleSheet.create({
  wrap: {
    minHeight: MIN_ROW_HEIGHT,
    padding: spacing.md,
    backgroundColor: colors.card,
    justifyContent: 'center',
  },
  title: { ...typography.body, color: colors.text },
  subtitle: { ...typography.bodySmall, color: colors.textSecondary, marginTop: spacing.xs },
});
