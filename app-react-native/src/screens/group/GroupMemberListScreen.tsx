function memberToCommonItem(
  m: GroupMember,
  t: (key: string) => string,
): CommonMemberItem {
  const displayName =
    m.showNickName ||
    m.remarkGroupNickName ||
    m.remarkNickName ||
    m.nickName ||
    `${t('common.user')}${m.userId}`;
  return {
    id: m.userId,
    displayName,
    avatarUrl: resolveAvatarUrl(m.headImage),
    isOwner: m.isOwner,
    isManager: m.isManager,
    isMuted: m.isMuted,
  };
}

export function GroupMemberListScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();
  const { groupId } = route.params;
  const [members, setMembers] = useState<GroupMember[]>([]);

  useEffect(() => {
    groupApi.getGroupMembers(groupId).then(r => {
      if (r.code === 200 && r.data) {
        const list = (r.data as GroupMember[]).filter(m => !m.quit);
        setMembers(list);
      }
    });
  }, [groupId]);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('group.members.title', { count: members.length })}
        onBack={() => navigation.goBack()}
      />
      <FlatList
        data={members}
        keyExtractor={item => `${item.userId}-${item.groupId}`}
        renderItem={({ item }) => (
          <MemberListRow item={memberToCommonItem(item, t)} />
        )}
        contentContainerStyle={{ paddingBottom: insets.bottom + 12 }}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
});
