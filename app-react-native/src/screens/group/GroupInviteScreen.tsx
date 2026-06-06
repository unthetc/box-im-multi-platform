function friendToSelectorItem(item: FriendItem): MemberSelectorItem {
  const name =
    item.remarkNickName ||
    item.nickName ||
    item.userName ||
    i18n.t('common.userWithId', { id: item.id });
  return {
    id: item.id,
    displayName: name,
    avatarUrl: resolveAvatarUrl(item.headImageThumb || item.headImage),
    hidden: item.disabled,
  };
}

export function GroupInviteScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();
  const { groupId } = route.params;
  const friends = useAppSelector(selectFriends);
  const [memberIds, setMemberIds] = useState<number[]>([]);
  const [selectorVisible, setSelectorVisible] = useState(true);

  React.useEffect(() => {
    groupApi.getGroupMembers(groupId).then(r => {
      if (r.code === 200 && r.data) {
        const ids = (r.data as { userId: number }[]).map(m => m.userId);
        setMemberIds(ids);
      }
    });
  }, [groupId]);

  const friendItems = useMemo(() => {
    const inGroup = new Set(memberIds);
    return friends
      .filter(f => !f.deleted)
      .map(f => ({
        ...f,
        disabled: inGroup.has(f.id),
      }));
  }, [friends, memberIds]);

  const selectorItems = useMemo(
    () => friendItems.map(item => friendToSelectorItem(item)),
    [friendItems],
  );

  const onInvite = async (selectedIds: number[]) => {
    if (selectedIds.length === 0) return;
    const res = await groupApi.inviteMembers(groupId, selectedIds);
    if (res.code === 200) {
      Toast.show(t('group.invite.success'), { type: 'success' });
      navigation.goBack();
    } else {
      Toast.show(res.message ?? t('common.failed'), { type: 'error' });
    }
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('group.invite.title')}
        onBack={() => navigation.goBack()}
      />
      <BaseMemberSelectorModal
        visible={selectorVisible}
        title={t('group.invite.title')}
        mode="INVITE"
        items={selectorItems}
        searchPlaceholder={t('group.invite.search')}
        onClose={() => {
          setSelectorVisible(false);
          navigation.goBack();
        }}
        onConfirm={onInvite}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
});
