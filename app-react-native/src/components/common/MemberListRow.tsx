export interface CommonMemberItem {
  id: number;
  displayName: string;
  avatarUrl: string | null;
  disabled?: boolean;
  selected?: boolean;
  badge?: string;
  isOwner?: boolean;
  isManager?: boolean;
  isMuted?: boolean;
interface MemberListRowProps {
  item: CommonMemberItem;
  showCheckbox?: boolean;
  onPress?: () => void;
  onLongPress?: () => void;
  rightElement?: React.ReactNode;
}

export function MemberListRow({
  item,
  showCheckbox = false,
  onPress,
  onLongPress,
  rightElement,
}: MemberListRowProps) {
  const { t } = useTranslation();
  const content = (
    <>
      {showCheckbox && (
        <View style={[styles.checkbox, item.selected && styles.checkboxSelected]}>
          {item.selected ? <IconFont name="check" size={18} color={colors.card} /> : null}
        </View>
      )}
      <AvatarWithOnlineDot
        size={44}
        radius={8}
        uri={item.avatarUrl}
        name={item.displayName}
        style={styles.avatar}
        showOnline={item.showOnline ?? false}
        online={item.online ?? false}
      />
      <View style={styles.info}>
        <Text
          style={[styles.name, item.disabled && styles.nameDisabled]}
          numberOfLines={1}
        >
          {item.displayName}
          {item.isOwner
            ? t('memberList.ownerSuffix')
            : item.isManager
              ? t('memberList.managerSuffix')
              : ''}
          {item.isMuted ? t('memberList.mutedSuffix') : ''}
        </Text>
        {item.badge ? <Text style={styles.badge}>{item.badge}</Text> : null}
      </View>
      {rightElement ? <View style={styles.rightWrap}>{rightElement}</View> : null}
    </>
  );

  if (showCheckbox || onPress || onLongPress) {
    return (
      <TouchableOpacity
        style={styles.row}
        onPress={item.disabled ? undefined : onPress}
        onLongPress={onLongPress}
        disabled={item.disabled}
        activeOpacity={0.7}
        delayLongPress={onLongPress ? 400 : undefined}
      >
        {content}
      </TouchableOpacity>
    );
  }
  return <View style={styles.row}>{content}</View>;
}

const styles = StyleSheet.create({
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 12,
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  checkbox: {
    width: 20,
    height: 20,
    borderRadius: 10,
    borderWidth: 2,
    borderColor: colors.border,
    marginRight: 8,
    alignItems: 'center',
    justifyContent: 'center',
  },
  checkboxSelected: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  checkMark: { color: colors.card, fontSize: 14, fontWeight: 'bold' },
  avatar: {
    marginRight: 12,
  },
  info: { flex: 1, flexDirection: 'row', alignItems: 'center', flexWrap: 'wrap' },
  name: { fontSize: 16, color: colors.text, flexShrink: 1 },
  nameDisabled: { color: colors.textSecondary },
  badge: { fontSize: 12, color: colors.textSecondary, marginLeft: 6 },
  rightWrap: { marginLeft: 8 },
});
