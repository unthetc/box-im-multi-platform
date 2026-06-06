const HEADER_HEIGHT = 44;
const MIN_TOUCH = 44;

interface NavHeaderProps {
export function NavHeader({ title = '', titleElement, onBack, rightElement }: NavHeaderProps) {
  return (
    <View style={styles.header}>
      {onBack ? (
        <TouchableOpacity
          style={styles.backBtn}
          onPress={onBack}
          hitSlop={{ top: 12, bottom: 12, left: 12, right: 12 }}
          activeOpacity={0.7}
        >
          <BackIcon size={24} color={colors.primary} />
        </TouchableOpacity>
      ) : null}
      {titleElement != null ? (
        <View style={styles.titleWrap}>{titleElement}</View>
      ) : (
        <Text style={styles.title} numberOfLines={1}>{title}</Text>
      )}
      {rightElement ? (
        <View style={styles.rightWrap}>{rightElement}</View>
      ) : (
        onBack ? <View style={styles.placeholder} /> : null
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  header: {
    height: HEADER_HEIGHT,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
    position: 'relative',
  },
  backBtn: {
    position: 'absolute',
    left: spacing.sm,
    top: 0,
    bottom: 0,
    minWidth: MIN_TOUCH,
    justifyContent: 'center',
    paddingHorizontal: spacing.sm,
    zIndex: 1,
  },
  titleWrap: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    minWidth: 0,
    marginHorizontal: spacing.sm,
  },
  title: {
    ...typography.title,
    color: colors.text,
    maxWidth: '60%',
    textAlign: 'center',
  },
  rightWrap: {
    position: 'absolute',
    right: spacing.sm,
    top: 0,
    bottom: 0,
    minWidth: MIN_TOUCH,
    justifyContent: 'center',
    paddingHorizontal: spacing.sm,
    zIndex: 1,
  },
  placeholder: {
    position: 'absolute',
    right: spacing.sm,
    width: MIN_TOUCH,
  },
});
