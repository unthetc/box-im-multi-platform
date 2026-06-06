function MemberAvatar({
  headImage,
  name,
  onPress,
}: {
  headImage: string | null;
  name: string;
  onPress: () => void;
}) {
  const url = resolveAvatarUrl(headImage);
  return (
    <TouchableOpacity style={styles.memberItem} onPress={onPress}>
      <Avatar
        size={48}
        radius={8}
        uri={url}
        name={name}
        style={styles.memberAvatar}
        textColor={colors.card}
        backgroundColor={colors.primary}
      />
      <Text style={styles.memberName} numberOfLines={1}>
        {name}
      </Text>
    </TouchableOpacity>
  );
}

type Route = RouteProp<GroupStackParamList, 'GroupDetail'>;
type Nav = CompositeNavigationProp<
  NativeStackNavigationProp<GroupStackParamList, 'GroupDetail'>,
  CompositeNavigationProp<
    BottomTabNavigationProp<MainTabParamList>,
    NativeStackNavigationProp<ChatStackParamList>
  >
>;

export function GroupDetailScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const dispatch = useAppDispatch();
  const { groupId } = route.params;
  const user = useAppSelector(s => s.auth.user);
  const group = useAppSelector(selectGroupById(groupId));
  const chats = useAppSelector(selectChats);
  const chatId = getChatId('GROUP', groupId);
  const [members, setMembers] = useState<GroupMember[]>([]);
  const [groupInfo, setGroupInfo] = useState<Group | null>(null);
  const [sendCardVisible, setSendCardVisible] = useState(false);
  const [quitSheetVisible, setQuitSheetVisible] = useState(false);
  const [memberSelectorVisible, setMemberSelectorVisible] = useState(false);
  const [memberManageMode, setMemberManageMode] =
    useState<GroupManageMode>('REMOVE');

  useEffect(() => {
    dispatch(loadGroups());
  }, [dispatch, groupId]);
  useFocusEffect(
    React.useCallback(() => {
      let active = true;

      const fetchDetail = async () => {
        try {
          const infoRes = await groupApi.getGroupInfo(groupId);
          if (!active) return;
          if (infoRes.code === 200 && infoRes.data) {
            const g = infoRes.data as Group;
            dispatch(updateGroup(g));
            setGroupInfo(g);
          }

          const membersRes = await groupApi.getGroupMembers(groupId);
          if (!active) return;
          if (membersRes.code === 200 && membersRes.data) {
            setMembers(membersRes.data as GroupMember[]);
          }
        } catch {
          // 忽略刷新失败，保持已有数据
        }
      };

      fetchDetail();

      return () => {
        active = false;
      };
    }, [groupId, dispatch]),
  );

  const g = group ?? groupInfo;
  const displayName =
    g?.remarkGroupName || g?.name || t('group.detail.defaultName');
  const isOwner = g?.ownerId === user?.id;
  const myMember = members.find(m => m.userId === user?.id);
  const isManager = myMember?.isManager === true;
  const canManageMember = isOwner || isManager;
  const hasQuit = !g || g.quit === true;
  const canInviteMember =
    !hasQuit && (canManageMember || !!(g as any)?.isAllowInvite);
  const canShareGroup =
    !hasQuit && (canManageMember || !!(g as any)?.isAllowShareCard);
  const handleBack = () => {
    if (navigation.canGoBack()) {
      navigation.goBack();
      return;
    }
    const parentNav = (navigation as any).getParent?.();
    if (route.params.backToChat) {
      parentNav?.navigate?.('Chat', {
        screen: 'ChatBox',
        params: route.params.backToChat,
      });
      return;
    }
    parentNav?.navigate?.('Group', { screen: 'GroupList' });
  };

  const goChat = () => {
    const chatInfo = {
      type: 'GROUP' as const,
      targetId: groupId,
      showName: displayName,
      headImage: g?.headImage ?? null,
      isDnd: g?.isDnd ?? false,
      isTop: g?.isTop ?? false,
    };
    dispatch(openChat(chatInfo));
    const chatId = getChatId('GROUP', groupId);
    navigation.navigate('Chat', {
      screen: 'ChatBox',
      params: { chatId, type: 'GROUP', targetId: groupId },
    });
  };

  const toggleDnd = async () => {
    const next = !(g?.isDnd ?? false);
    try {
      const res = await groupApi.setGroupDnd(groupId, next);
      if (res.code === 200) dispatch(updateGroup({ ...g!, isDnd: next }));
    } catch {}
  };

  const toggleTop = async () => {
    const next = !(g?.isTop ?? false);
    try {
      const res = await groupApi.setGroupTop(groupId, next);
      if (res.code === 200) dispatch(updateGroup({ ...g!, isTop: next }));
    } catch {}
  };

  const doDissolve = () => {
    ConfirmModal.show({
      title: t('group.detail.dismiss'),
      message: t('group.detail.dismissConfirm', { name: displayName }),
      cancelText: t('common.cancel'),
      confirmText: t('group.detail.dismissButton'),
      danger: true,
      onConfirm: async () => {
        try {
          const res = await groupApi.dissolveGroup(groupId);
          if (res.code === 200) {
            dispatch(removeGroup(groupId));
            dispatch(removeChat(chatId));
            handleBack();
          } else
            Toast.show(res.message ?? t('common.operationFailed'), {
              type: 'error',
            });
        } catch (e) {
          Toast.show(
            e instanceof Error ? e.message : t('common.operationFailed'),
            { type: 'error' },
          );
        }
      },
    });
  };

  const doQuitWithClean = (cleanMessage: boolean) => {
    ConfirmModal.show({
      title: t('group.detail.quit'),
      message: t('group.detail.quitWithMessage'),
      cancelText: t('common.cancel'),
      confirmText: t('group.detail.quit'),
      danger: true,
      onConfirm: async () => {
        try {
          const res = await groupApi.quitGroup(groupId);
          if (res.code === 200) {
            dispatch(removeGroup(groupId));
            if (cleanMessage) dispatch(removeChat(chatId));
            handleBack();
          } else
            Toast.show(res.message ?? t('common.operationFailed'), {
              type: 'error',
            });
        } catch (e) {
          Toast.show(
            e instanceof Error ? e.message : t('common.operationFailed'),
            { type: 'error' },
          );
        }
      },
    });
  };

  const onQuit = () => setQuitSheetVisible(true);

  const doCleanMessage = () => {
    ConfirmModal.show({
      title: t('group.detail.clearHistory'),
      message: t('group.detail.clearHistoryConfirm', { name: displayName }),
      cancelText: t('common.cancel'),
      confirmText: t('common.confirm'),
      danger: true,
      onConfirm: () => {
        const uid = user?.id;
        if (uid) {
          chatDb.clearMessages(uid, chatId).catch(() => {});
        }
        dispatch(clearChatMessages(chatId));
        emitClearMessages(chatId);
        Toast.show(
          t('group.detail.clearHistorySuccess', { name: displayName }),
          { type: 'success' },
        );
      },
    });
  };

  const onSendCardSelect = async (targetChat: {
    type: string;
    targetId: number;
    id: string;
  }) => {
    setSendCardVisible(false);
    try {
      const tokenRes = await groupApi.generateGroupCardToken(groupId);
      if (tokenRes.code !== 200 || !tokenRes.data?.token) {
        Toast.show(t('common.failed'), { type: 'error' });
        return;
      }
      const td = tokenRes.data;
      const typeNum = typeof td.type === 'number' ? td.type : 0;
      const expiredInVal =
        td.expiredIn !== undefined && td.expiredIn !== null
          ? td.expiredIn
          : null;
      const cardData = {
        groupId,
        groupName: displayName,
        headImage: g?.headImage ?? '',
        token: {
          token: td.token,
          type: typeNum,
          expiredIn: expiredInVal,
        },
      };
      const content = JSON.stringify(cardData);
      if (targetChat.type === 'PRIVATE') {
        const res = await messageApi.sendPrivateMessage({
          recvId: targetChat.targetId,
          content,
          type: MESSAGE_TYPE.GROUP_CARD,
        });
        if (res.code === 200)
          Toast.show(t('common.sendSuccess'), { type: 'success' });
        else
          Toast.show(res.message ?? t('common.sendFailed'), { type: 'error' });
      } else {
        const res = await messageApi.sendGroupMessage({
          groupId: targetChat.targetId,
          content,
          type: MESSAGE_TYPE.GROUP_CARD,
        });
        if (res.code === 200)
          Toast.show(t('common.sendSuccess'), { type: 'success' });
        else
          Toast.show(res.message ?? t('common.sendFailed'), { type: 'error' });
      }
    } catch {
      Toast.show(t('common.sendFailed'), { type: 'error' });
    }
  };

  const goComplaint = () => {
    (navigation as any).getParent?.()?.navigate?.('Mine', {
      screen: 'ComplaintInitiate',
      params: { type: 2, id: groupId, name: displayName },
    });
  };

  const selectorMembers = React.useMemo((): MemberSelectorItem[] => {
    const currentUserId = user?.id ?? 0;
    const ownerId = g?.ownerId ?? 0;
    const baseMembers = members.filter(m => !m.quit);
    const hideManagerForNonOwner = !isOwner;

    if (memberManageMode === 'REMOVE') {
      return baseMembers
        .filter(m => m.userId !== currentUserId && m.userId !== ownerId)
        .filter(m => !(hideManagerForNonOwner && m.isManager))
        .map(m => ({
          id: m.userId,
          displayName:
            m.showNickName ||
            m.remarkGroupNickName ||
            m.remarkNickName ||
            m.nickName ||
            t('common.userWithId', { id: m.userId }),
          avatarUrl: resolveAvatarUrl(m.headImage),
          isOwner: m.isOwner,
          isManager: m.isManager,
          isMuted: m.isMuted,
        }));
    }

    if (memberManageMode === 'MUTE') {
      return baseMembers
        .filter(m => !m.isMuted)
        .filter(m => m.userId !== currentUserId && m.userId !== ownerId)
        .filter(m => !(hideManagerForNonOwner && m.isManager))
        .map(m => ({
          id: m.userId,
          displayName:
            m.showNickName ||
            m.remarkGroupNickName ||
            m.remarkNickName ||
            m.nickName ||
            t('common.userWithId', { id: m.userId }),
          avatarUrl: resolveAvatarUrl(m.headImage),
          isOwner: m.isOwner,
          isManager: m.isManager,
          isMuted: m.isMuted,
        }));
    }

    return baseMembers
      .filter(m => !!m.isMuted)
      .filter(m => !(hideManagerForNonOwner && m.isManager))
      .map(m => ({
        id: m.userId,
        displayName:
          m.showNickName ||
          m.remarkGroupNickName ||
          m.remarkNickName ||
          m.nickName ||
          t('common.userWithId', { id: m.userId }),
        avatarUrl: resolveAvatarUrl(m.headImage),
        isOwner: m.isOwner,
        isManager: m.isManager,
        isMuted: m.isMuted,
      }));
  }, [g?.ownerId, isOwner, memberManageMode, members, t, user?.id]);

  const onMemberManageConfirm = async (userIds: number[]) => {
    if (userIds.length === 0) {
      setMemberSelectorVisible(false);
      return;
    }

    try {
      if (memberManageMode === 'REMOVE') {
        const res = await groupApi.removeMembers(groupId, userIds);
        if (res.code === 200) {
          setMembers(prev => prev.filter(m => !userIds.includes(m.userId)));
          if (g) {
            const prevCount =
              g.memberCount ?? members.filter(m => !m.quit).length;
            dispatch(
              updateGroup({
                ...g,
                memberCount: Math.max(prevCount - userIds.length, 0),
              }),
            );
          }
          Toast.show(t('common.operationSuccess'), { type: 'success' });
        } else {
          Toast.show(res.message ?? t('common.operationFailed'), {
            type: 'error',
          });
        }
        return;
      } else {
        const isMuted = memberManageMode === 'MUTE';
        const res = await groupApi.muteMembers(groupId, userIds, isMuted);
        if (res.code === 200) {
          setMembers(prev =>
            prev.map(member =>
              userIds.includes(member.userId) ? { ...member, isMuted } : member,
            ),
          );
          Toast.show(t('common.operationSuccess'), { type: 'success' });
        } else {
          Toast.show(res.message ?? t('common.operationFailed'), {
            type: 'error',
          });
        }
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.operationFailed'), {
        type: 'error',
      });
    } finally {
      setMemberSelectorVisible(false);
    }
  };

  const doJoin = async () => {
    try {
      const res = await groupApi.joinGroup(groupId);
      if (res.code === 200 && res.data) {
        dispatch(addGroup(res.data as Group));
        dispatch(loadGroups());
        setGroupInfo(res.data as Group);
        Toast.show(t('group.detail.joinSuccess', { name: displayName }), {
          type: 'success',
        });
      } else {
        Toast.show(res.message ?? t('group.detail.joinFailed'), {
          type: 'error',
        });
      }
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('group.detail.joinFailed'),
        { type: 'error' },
      );
    }
  };

  if (!g) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <NavHeader title={t('group.detail.title')} onBack={handleBack} />
        <Text style={styles.empty}>{t('group.detail.loading')}</Text>
      </View>
    );
  }

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('group.detail.title')}
        onBack={handleBack}
        rightElement={
          canShareGroup ? (
            <TouchableOpacity
              onPress={() =>
                (navigation as any).getParent?.()?.navigate?.('Chat', {
                  screen: 'ContactSelector',
                  params: { type: 'share_group', targetId: groupId },
                })
              }
              hitSlop={{ top: 8, bottom: 8, left: 8, right: 8 }}
            >
              <IconFont name="forward" size={20} color={colors.text} />
            </TouchableOpacity>
          ) : null
        }
      />
      <ScrollView
        style={{ flex: 1 }}
        contentContainerStyle={{ paddingBottom: insets.bottom + 16 }}
      >
      <View style={styles.section}>
        {!hasQuit && (
          <View style={styles.memberBlock}>
            <View style={styles.memberGrid}>
              {canInviteMember && (
                <TouchableOpacity
                  style={styles.memberItem}
                  onPress={() => navigation.navigate('GroupInvite', { groupId })}
                >
                  <View style={styles.memberAddBtn}>
                    <Text style={styles.memberAddIcon}>+</Text>
                  </View>
                  <Text style={styles.memberName}>{t('group.detail.invite')}</Text>
                </TouchableOpacity>
              )}
              {canManageMember && (
                <>
                  <TouchableOpacity
                    style={styles.memberItem}
                    onPress={() => {
                      setMemberManageMode('REMOVE');
                      setMemberSelectorVisible(true);
                    }}
                  >
                    <View style={styles.memberToolsBtn}>
                      <Text style={styles.memberToolsIcon}>−</Text>
                    </View>
                    <Text style={styles.memberName}>
                      {t('group.detail.remove')}
                    </Text>
                  </TouchableOpacity>
                  <TouchableOpacity
                    style={styles.memberItem}
                    onPress={() => {
                      setMemberManageMode('MUTE');
                      setMemberSelectorVisible(true);
                    }}
                  >
                    <View style={styles.memberToolsBtn}>
                      <IconFont name="mic-off" size={20} color={colors.text} />
                    </View>
                    <Text style={styles.memberName}>{t('group.detail.mute')}</Text>
                  </TouchableOpacity>
                  <TouchableOpacity
                    style={styles.memberItem}
                    onPress={() => {
                      setMemberManageMode('UNMUTE');
                      setMemberSelectorVisible(true);
                    }}
                  >
                    <View style={styles.memberToolsBtn}>
                      <IconFont name="volume-high" size={20} color={colors.text} />
                    </View>
                    <Text style={styles.memberName}>
                      {t('group.detail.unmute')}
                    </Text>
                  </TouchableOpacity>
                </>
              )}
              {members
                .filter(m => !m.quit)
                .slice(
                  0,
                  Math.max(
                    0,
                    15 - (canInviteMember ? 1 : 0) - (canManageMember ? 3 : 0),
                  ),
                )
                .map(item => (
                  <MemberAvatar
                    key={`${item.userId}-${item.groupId}`}
                    headImage={item.headImage}
                    name={
                      (item as any).showNickName ||
                      item.remarkGroupNickName ||
                      item.remarkNickName ||
                      item.nickName ||
                      t('common.userWithId', { id: item.userId })
                    }
                    onPress={() =>
                      (navigation as any).getParent?.()?.navigate?.('Friend', {
                        screen: 'FriendDetail',
                        params: {
                          friendId: item.userId,
                          backToGroupId: groupId,
                          backToChat: route.params.backToChat,
                        },
                      })
                    }
                  />
                ))}
            </View>
            <TouchableOpacity
              style={styles.memberMore}
              onPress={() => navigation.navigate('GroupMemberList', { groupId })}
            >
              <Text style={styles.memberMoreText}>
                {t('group.detail.viewAllMembers', { count: members.length })}
              </Text>
              <IconFont name="chevron-right" size={20} color={colors.border} />
            </TouchableOpacity>
          </View>
        )}

        <View style={styles.infoRow}>
          <Text style={styles.infoLabel}>{t('group.detail.name')}</Text>
          <Text style={styles.infoValue} numberOfLines={1}>
            {g.name}
          </Text>
        </View>
        {!hasQuit && (
          <>
            <TouchableOpacity
              style={styles.row}
              onPress={() => navigation.navigate('GroupQrCode', { groupId })}
            >
              <Text style={styles.rowText}>{t('group.detail.qrCode')}</Text>
              <IconFont name="chevron-right" size={20} color={colors.border} />
            </TouchableOpacity>

            {!!g.notice && (
              <View style={styles.noticeRowCard}>
                <Text style={styles.infoLabel}>{t('group.detail.notice')}</Text>
                <Text style={styles.noticeValue}>{g.notice}</Text>
              </View>
            )}
          </>
        )}
        {!hasQuit && (
          <TouchableOpacity
            style={styles.row}
            onPress={() =>
              (navigation as any).navigate('GroupEdit', { groupId })
            }
          >
            <Text style={styles.rowText}>{t('group.edit.title')}</Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
        )}
      </View>
      {!hasQuit && (
        <View style={styles.section}>
          <TouchableOpacity style={styles.row} onPress={toggleDnd}>
            <Text style={styles.rowText}>{t('group.detail.dnd')}</Text>
            <Text style={styles.rowValue}>
              {g.isDnd ? t('group.detail.dndOn') : t('group.detail.dndOff')}
            </Text>
          </TouchableOpacity>
          <TouchableOpacity style={styles.row} onPress={toggleTop}>
            <Text style={styles.rowText}>{t('group.detail.top')}</Text>
            <Text style={styles.rowValue}>
              {g.isTop ? t('group.detail.topOn') : t('group.detail.topOff')}
            </Text>
          </TouchableOpacity>
        </View>
      )}
      {!hasQuit && (
        <View style={styles.section}>
          <TouchableOpacity
            style={styles.row}
            onPress={() =>
              (navigation as any).getParent?.()?.navigate?.('Chat', {
                screen: 'ChatHistory',
                params: { chatId, type: 'GROUP', targetId: groupId },
              })
            }
          >
            <Text style={styles.rowText}>{t('group.detail.searchHistory')}</Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
          <TouchableOpacity style={styles.row} onPress={doCleanMessage}>
            <Text style={styles.rowText}>{t('group.detail.clearHistory')}</Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
          {canManageMember && (
            <TouchableOpacity
              style={styles.row}
              onPress={() =>
                (navigation as any).navigate('GroupManager', { groupId })
              }
            >
              <Text style={styles.rowText}>{t('group.manager.title')}</Text>
              <IconFont name="chevron-right" size={20} color={colors.border} />
            </TouchableOpacity>
          )}
          <TouchableOpacity style={styles.row} onPress={goComplaint}>
            <Text style={styles.rowText}>{t('group.detail.complaint')}</Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
        </View>
      )}
      <View style={styles.section}>
        {hasQuit ? (
          <TouchableOpacity
            style={[styles.row, styles.primaryRow]}
            onPress={doJoin}
          >
            <Text style={styles.primaryRowText}>{t('group.detail.join')}</Text>
          </TouchableOpacity>
        ) : (
          <>
            <TouchableOpacity
              style={[styles.row, styles.primaryActionRow]}
              onPress={goChat}
            >
              <Text style={styles.primaryActionText}>
                {t('group.detail.sendMessage')}
              </Text>
            </TouchableOpacity>
            {isOwner ? (
              <TouchableOpacity
                style={[styles.row, styles.secondaryActionRow]}
                onPress={doDissolve}
              >
                <Text style={styles.secondaryActionText}>
                  {t('group.detail.dismiss')}
                </Text>
              </TouchableOpacity>
            ) : (
              <TouchableOpacity
                style={[styles.row, styles.secondaryActionRow]}
                onPress={onQuit}
              >
                <Text style={styles.secondaryActionText}>
                  {t('group.detail.quit')}
                </Text>
              </TouchableOpacity>
            )}
          </>
        )}
      </View>
      </ScrollView>
      <ActionSheet
        visible={quitSheetVisible}
        title={t('group.detail.quit')}
        options={[
          {
            label: t('group.detail.quitOnly'),
            onPress: () => {
              setQuitSheetVisible(false);
              doQuitWithClean(false);
            },
          },
          {
            label: t('group.detail.quitWithHistory'),
            onPress: () => {
              setQuitSheetVisible(false);
              doQuitWithClean(true);
            },
            destructive: true,
          },
        ]}
        onCancel={() => setQuitSheetVisible(false)}
        cancelLabel={t('common.cancel')}
      />
      <BaseMemberSelectorModal
        visible={memberSelectorVisible}
        title={
          memberManageMode === 'REMOVE'
            ? t('group.detail.remove')
            : memberManageMode === 'MUTE'
            ? t('group.detail.mute')
            : t('group.detail.unmute')
        }
        mode={memberManageMode}
        items={selectorMembers}
        searchPlaceholder={t('group.members.search')}
        onClose={() => setMemberSelectorVisible(false)}
        onConfirm={onMemberManageConfirm}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  empty: { padding: 24, color: colors.placeholder },
  section: {
    backgroundColor: colors.card,
    marginTop: 12,
    paddingHorizontal: 16,
  },
  memberBlock: {
    paddingTop: 10,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  infoRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 14,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  infoLabel: { width: 100, fontSize: 15, color: colors.textSecondary },
  infoValue: { flex: 1, fontSize: 15, color: colors.text, textAlign: 'right' },
  noticeRowCard: {
    paddingVertical: 14,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  noticeValue: {
    marginTop: 8,
    fontSize: 14,
    color: colors.textSecondary,
    lineHeight: 20,
  },
  sectionRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginTop: 16,
    marginBottom: 8,
  },
  sectionTitle: { fontSize: 14, color: colors.textSecondary },
  link: { fontSize: 14, color: colors.primary },
  memberGrid: { flexDirection: 'row', flexWrap: 'wrap', paddingVertical: 8 },
  memberItem: { width: '20%', alignItems: 'center', marginBottom: 16 },
  memberAvatar: {
    borderRadius: 8,
    marginBottom: 6,
  },
  memberAddBtn: {
    width: 48,
    height: 48,
    borderRadius: 8,
    borderWidth: 1,
    borderColor: colors.border,
    borderStyle: 'dashed',
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 6,
  },
  memberAddIcon: { fontSize: 24, color: colors.placeholder },
  memberToolsBtn: {
    width: 48,
    height: 48,
    borderRadius: 8,
    backgroundColor: colors.border,
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 6,
  },
  memberToolsIcon: { fontSize: 20 },
  memberName: {
    fontSize: 12,
    color: colors.textSecondary,
    textAlign: 'center',
    maxWidth: 56,
  },
  memberMore: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 12,
    marginTop: 4,
  },
  memberMoreText: { fontSize: 14, color: colors.placeholder },
  memberMoreArrow: { fontSize: 14, color: colors.placeholder, marginLeft: 4 },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 14,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  rowText: { fontSize: 16, color: colors.text },
  rowValue: { fontSize: 14, color: colors.textSecondary },
  rowDanger: { borderBottomWidth: 0 },
  rowTextDanger: { fontSize: 16, color: colors.danger },
  primaryRow: {
    paddingVertical: 14,
    alignItems: 'center',
    backgroundColor: colors.primary + '20',
    borderRadius: 8,
    marginVertical: 4,
  },
  primaryRowText: { fontSize: 16, color: colors.primary, fontWeight: '600' },
  primaryActionRow: {
    justifyContent: 'center',
    borderRadius: 8,
    backgroundColor: colors.primary,
    borderBottomWidth: 0,
    marginTop: 8,
    marginBottom: 8,
  },
  primaryActionText: { fontSize: 16, color: colors.card, fontWeight: '600' },
  secondaryActionRow: {
    justifyContent: 'center',
    borderRadius: 8,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.card,
    borderBottomWidth: 1,
    marginBottom: 8,
  },
  secondaryActionText: { fontSize: 16, color: colors.danger, fontWeight: '600' },
  arrow: { fontSize: 18, color: colors.placeholder },
});
