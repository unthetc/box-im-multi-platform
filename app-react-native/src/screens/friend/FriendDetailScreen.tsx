export function FriendDetailScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const dispatch = useAppDispatch();
  const { friendId } = route.params;
  const user = useAppSelector(s => s.auth.user);
  const friend = useAppSelector(selectFriendById(friendId));
  const chats = useAppSelector(selectChats);
  const chat = useAppSelector(selectChatByInfo('PRIVATE', friendId));
  const chatId = getChatId('PRIVATE', friendId);
  const [remark, setRemark] = useState(friend?.remarkNickName ?? '');
  const [saving, setSaving] = useState(false);
  const [showRemarkEditor, setShowRemarkEditor] = useState(false);
  const [sendCardVisible, setSendCardVisible] = useState(false);
  const [userInfo, setUserInfo] = useState<UserInfo | null>(null);
  const [deleteSheetVisible, setDeleteSheetVisible] = useState(false);

  useEffect(() => {
    dispatch(loadFriends());
  }, [dispatch, friendId]);
  useEffect(() => {
    setRemark(friend?.remarkNickName ?? friend?.nickName ?? '');
  }, [friend?.remarkNickName, friend?.nickName]);

  // 拿到 isInBlacklist 等字段
  useEffect(() => {
    (async () => {
      try {
        const res = await userApi.getUserFind(friendId);
        if (res.code === 200 && res.data) {
          setUserInfo(res.data as UserInfo);
        }
      } catch {
        // 忽略用户信息拉取错误，不影响基础功能
      }
    })();
  }, [friendId]);

  const displayName =
    friend?.remarkNickName ||
    friend?.nickName ||
    friend?.userName ||
    userInfo?.nickName ||
    userInfo?.userName ||
    t('friend.detail.defaultName');

  const inBlacklist =
    userInfo?.isInBlacklist === true ||
    friend?.isBlacklist === true ||
    (friend as any)?.isInBlacklist === true;
  const handleBack = () => {
    if (navigation.canGoBack()) {
      navigation.goBack();
      return;
    }
    const parentNav = (navigation as any).getParent?.();
    if (route.params.backToGroupId) {
      parentNav?.navigate?.('Group', {
        screen: 'GroupDetail',
        params: {
          groupId: route.params.backToGroupId,
          backToChat: route.params.backToChat,
        },
      });
      return;
    }
    if (route.params.backToChat) {
      parentNav?.navigate?.('Chat', {
        screen: 'ChatBox',
        params: route.params.backToChat,
      });
      return;
    }
    parentNav?.navigate?.('Friend', { screen: 'FriendList' });
  };

  const avatarUrl = resolveAvatarUrl(
    userInfo?.headImageThumb ||
      userInfo?.headImage ||
      friend?.headImage ||
      null,
  );

  const goChat = () => {
    const chatInfo = {
      type: 'PRIVATE' as const,
      targetId: friendId,
      showName: displayName,
      headImage: friend?.headImage ?? null,
      isDnd: friend?.isDnd ?? false,
      isTop: friend?.isTop ?? false,
    };
    dispatch(openChat(chatInfo));
    const chatId = getChatId('PRIVATE', friendId);
    navigation.navigate('Chat', {
      screen: 'ChatBox',
      params: { chatId, type: 'PRIVATE', targetId: friendId },
    });
  };

  const startCall = (_mode: 'voice' | 'video') => {
    showAppStoreExperience();
  };

  const saveRemark = async () => {
    if (!isWithinTrimmedMax(remark, INPUT_LIMITS.friendRemarkMax)) {
      Toast.show(t('friend.detail.remarkLengthInvalid'), { type: 'info' });
      return;
    }
    setSaving(true);
    try {
      const res = await friendApi.updateFriendRemark(friendId, remark.trim());
      if (res.code === 200) {
        const newShowName =
          remark.trim() ||
          friend?.nickName ||
          friend?.userName ||
          t('friend.detail.defaultName');
        if (friend) {
          dispatch(
            updateFriend({
              ...friend,
              remarkNickName: remark.trim() || undefined,
            }),
          );
        }
        dispatch(updateChat({ chatId, changes: { showName: newShowName } }));
        dispatch(
          syncChatFromFriend({
            friendId,
            nickName: friend?.nickName,
            remarkNickName: remark.trim() || undefined,
            headImage: friend?.headImage ?? null,
            headImageThumb:
              userInfo?.headImageThumb ??
              userInfo?.headImage ??
              friend?.headImage ??
              null,
          }),
        );
        const state = store.getState();
        const userId = state.auth.user?.id;
        if (userId) {
          chatDb
            .save(userId, {
              chats: state.chat.chats,
              privateMsgMaxId: state.chat.privateMsgMaxId,
              groupMsgMaxId: state.chat.groupMsgMaxId,
              systemMsgSeqNo: state.chat.systemMsgSeqNo,
            })
            .catch(() => {});
        }
        dispatch(loadFriends());
      } else {
        Toast.show(res.message ?? t('common.saveFailed'), { type: 'error' });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.saveFailed'), {
        type: 'error',
      });
    } finally {
      setSaving(false);
    }
  };

  const toggleDnd = async () => {
    const next = !(friend?.isDnd ?? false);
    try {
      const res = await friendApi.setFriendDnd(friendId, next);
      if (res.code === 200) {
        if (friend) {
          dispatch(updateFriend({ ...friend, isDnd: next }));
        }
        if (chat) {
          dispatch(updateChat({ chatId, changes: { isDnd: next } }));
          const state = store.getState();
          const userId = state.auth.user?.id;
          if (userId) {
            chatDb
              .save(userId, {
                chats: state.chat.chats,
                privateMsgMaxId: state.chat.privateMsgMaxId,
                groupMsgMaxId: state.chat.groupMsgMaxId,
                systemMsgSeqNo: state.chat.systemMsgSeqNo,
              })
              .catch(() => {});
          }
        }
      }
    } catch {}
  };

  const toggleTop = async () => {
    const next = !(friend?.isTop ?? false);
    try {
      const res = await friendApi.setFriendTop(friendId, next);
      if (res.code === 200) {
        if (friend) {
          dispatch(updateFriend({ ...friend, isTop: next }));
        }
        if (chat) {
          dispatch(updateChat({ chatId, changes: { isTop: next } }));
          const state = store.getState();
          const userId = state.auth.user?.id;
          if (userId) {
            chatDb
              .save(userId, {
                chats: state.chat.chats,
                privateMsgMaxId: state.chat.privateMsgMaxId,
                groupMsgMaxId: state.chat.groupMsgMaxId,
                systemMsgSeqNo: state.chat.systemMsgSeqNo,
              })
              .catch(() => {});
          }
        }
      }
    } catch {}
  };

  const doDelete = (cleanMessage: boolean) => {
    ConfirmModal.show({
      title: t('friend.detail.delete'),
      message: t('friend.detail.deleteConfirm', {
        name: displayName,
        cleanHint: cleanMessage ? t('friend.detail.deleteWithHistory') : '',
      }),
      cancelText: t('common.cancel'),
      confirmText: t('common.confirm'),
      danger: true,
      onConfirm: async () => {
        try {
          const res = await friendApi.deleteFriend(friendId);
          if (res.code === 200) {
            dispatch(removeFriend(friendId));
            if (cleanMessage) {
              dispatch(removeChat(chatId));
            }
            handleBack();
          } else {
            Toast.show(res.message ?? t('common.deleteFailed'), {
              type: 'error',
            });
          }
        } catch (e) {
          Toast.show(
            e instanceof Error ? e.message : t('common.deleteFailed'),
            { type: 'error' },
          );
        }
      },
    });
  };

  const onDeleteFriend = () => setDeleteSheetVisible(true);

  const doCleanMessage = () => {
    ConfirmModal.show({
      title: t('friend.detail.clearHistory'),
      message: t('friend.detail.clearHistoryConfirm', { name: displayName }),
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
          t('friend.detail.clearHistorySuccess', { name: displayName }),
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
    const cardData = {
      userId: friendId,
      nickName: displayName,
      headImage: friend?.headImage ?? null,
    };
    try {
      if (targetChat.type === 'PRIVATE') {
        const res = await messageApi.sendPrivateMessage({
          recvId: targetChat.targetId,
          content: JSON.stringify(cardData),
          type: MESSAGE_TYPE.USER_CARD,
        });
        if (res.code === 200)
          Toast.show(t('common.sendSuccess'), { type: 'success' });
        else
          Toast.show(res.message ?? t('common.sendFailed'), { type: 'error' });
      } else {
        const res = await messageApi.sendGroupMessage({
          groupId: targetChat.targetId,
          content: JSON.stringify(cardData),
          type: MESSAGE_TYPE.USER_CARD,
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
      params: { type: 1, id: friendId, name: displayName },
    });
  };

  const toggleBlacklist = () => {
    if (!friend) return;
    if (!inBlacklist) {
      ConfirmModal.show({
        title: t('friend.detail.blacklist'),
        message: t('friend.detail.blacklistConfirmMessage', {
          name: displayName,
        }),
        cancelText: t('common.cancel'),
        confirmText: t('common.confirm'),
        onConfirm: async () => {
          try {
            const res = await friendApi.addToBlacklist(friendId);
            if (res.code === 200) {
              dispatch(
                updateFriend({
                  ...friend,
                  isBlacklist: true,
                  isInBlacklist: true,
                }),
              );
              setUserInfo(prev =>
                prev ? { ...prev, isInBlacklist: true } : prev,
              );
              dispatch(loadFriends());
            } else {
              Toast.show(res.message ?? t('common.operationFailed'), {
                type: 'error',
              });
            }
          } catch (e) {
            Toast.show(
              e instanceof Error ? e.message : t('common.operationFailed'),
              { type: 'error' },
            );
          }
        },
      });
    } else {
      ConfirmModal.show({
        title: t('friend.detail.removeBlacklist'),
        message: t('friend.detail.removeBlacklistConfirm', {
          name: displayName,
        }),
        cancelText: t('common.cancel'),
        confirmText: t('common.confirm'),
        onConfirm: async () => {
          try {
            const res = await friendApi.removeFromBlacklist(friendId);
            if (res.code === 200) {
              dispatch(
                updateFriend({
                  ...friend,
                  isBlacklist: false,
                  isInBlacklist: false,
                }),
              );
              setUserInfo(prev =>
                prev ? { ...prev, isInBlacklist: false } : prev,
              );
              dispatch(loadFriends());
            } else {
              Toast.show(res.message ?? t('common.operationFailed'), {
                type: 'error',
              });
            }
          } catch (e) {
            Toast.show(
              e instanceof Error ? e.message : t('common.operationFailed'),
              { type: 'error' },
            );
          }
        },
      });
    }
  };

  if (!friend && friendId) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <NavHeader title={t('friend.detail.title')} onBack={handleBack} />
        <Text style={styles.empty}>{t('friend.detail.notFound')}</Text>
      </View>
    );
  }

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('friend.detail.title')}
        onBack={handleBack}
        rightElement={friend ? (
          <TouchableOpacity
            onPress={() =>
              (navigation as any).getParent?.()?.navigate?.('Chat', {
                screen: 'ContactSelector',
                params: { type: 'share_user', targetId: friendId },
              })
            }
            hitSlop={{ top: 10, bottom: 10, left: 10, right: 10 }}
          >
            <IconFont name="forward" size={20} color={colors.text} />
          </TouchableOpacity>
        ) : null}
      />
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={[
          styles.scrollContent,
          { paddingBottom: 24 + insets.bottom },
        ]}
        showsVerticalScrollIndicator={false}
      >
        <View style={styles.card}>
          <View style={styles.cardTopRow}>
            <Avatar
              size={72}
              radius={10}
              uri={avatarUrl}
              name={displayName}
              style={styles.avatar}
              textColor={colors.card}
              backgroundColor={colors.primary}
            />
            <View style={styles.cardInfo}>
              <Text style={styles.name}>{displayName}</Text>
              <Text style={styles.userIdText}>
                ID: {friend?.userName || friendId}
              </Text>
              <View style={styles.remarkRow}>
                <Text style={styles.remarkText}>
                  {t('friend.detail.remarkTitle')}
                  :
                  {' '}
                  {remark || t('friend.detail.remarkPlaceholder')}
                </Text>
                <TouchableOpacity
                  onPress={() => setShowRemarkEditor(v => !v)}
                  hitSlop={{ top: 10, bottom: 10, left: 10, right: 10 }}
                >
                  <IconFont name="edit" size={16} color={colors.textSecondary} />
                </TouchableOpacity>
              </View>
            </View>
          </View>
          {(friend?.signature || userInfo?.signature) ? (
            <>
              <View style={styles.cardDivider} />
              <Text style={styles.signature}>{friend?.signature || userInfo?.signature}</Text>
            </>
          ) : null}
        </View>

        {showRemarkEditor ? (
          <View style={styles.section}>
            <Text style={styles.sectionTitle}>
              {t('friend.detail.remarkTitle')} ({remark.length}/{INPUT_LIMITS.friendRemarkMax})
            </Text>
            <ThemedTextInput
              style={styles.input}
              value={remark}
              onChangeText={setRemark}
              placeholder={t('friend.detail.remarkPlaceholder')}
              maxLength={INPUT_LIMITS.friendRemarkMax}
            />
            <TouchableOpacity
              style={styles.primaryBtn}
              onPress={saveRemark}
              disabled={saving}
            >
              <Text style={styles.primaryBtnText}>
                {saving ? t('common.saving') : t('friend.detail.saveRemark')}
              </Text>
            </TouchableOpacity>
          </View>
        ) : null}

        <View style={styles.section}>
          <TouchableOpacity style={styles.row} onPress={toggleDnd}>
            <Text style={styles.rowText}>{t('friend.detail.dnd')}</Text>
            <Text style={styles.rowValue}>
              {friend?.isDnd
                ? t('friend.detail.dndOn')
                : t('friend.detail.dndOff')}
            </Text>
          </TouchableOpacity>
          <TouchableOpacity style={styles.row} onPress={toggleTop}>
            <Text style={styles.rowText}>{t('friend.detail.top')}</Text>
            <Text style={styles.rowValue}>
              {friend?.isTop
                ? t('friend.detail.topOn')
                : t('friend.detail.topOff')}
            </Text>
          </TouchableOpacity>
          <TouchableOpacity style={styles.row} onPress={toggleBlacklist}>
            <Text style={styles.rowText}>
              {inBlacklist
                ? t('friend.detail.removeBlacklist')
                : t('friend.detail.blacklist')}
            </Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
        </View>
        <View style={styles.section}>
          <TouchableOpacity
            style={styles.row}
            onPress={() =>
              (navigation as any)
                .getParent?.()
                ?.navigate?.('Chat', {
                  screen: 'ChatHistory',
                  params: { chatId, type: 'PRIVATE', targetId: friendId },
                })
            }
          >
            <Text style={styles.rowText}>
              {t('friend.detail.searchHistory')}
            </Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
          <TouchableOpacity style={styles.row} onPress={doCleanMessage}>
            <Text style={styles.rowText}>
              {t('friend.detail.clearHistory')}
            </Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
        </View>
        <View style={styles.section}>
          <TouchableOpacity style={styles.row} onPress={goComplaint}>
            <Text style={styles.rowText}>{t('friend.detail.complaint')}</Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
        </View>
        <View style={styles.actionArea}>
          <View style={styles.callRow}>
            <TouchableOpacity
              style={[styles.actionBtn, styles.primaryBtnAction, styles.halfBtn, styles.halfBtnLeft]}
              onPress={() => startCall('voice')}
            >
              <Text style={styles.actionBtnText}>{t('call.title.voice')}</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[styles.actionBtn, styles.primaryBtnAction, styles.halfBtn]}
              onPress={() => startCall('video')}
            >
              <Text style={styles.actionBtnText}>{t('call.title.video')}</Text>
            </TouchableOpacity>
          </View>
          <TouchableOpacity
            style={[styles.actionBtn, styles.primaryBtnAction]}
            onPress={goChat}
          >
            <Text style={styles.actionBtnText}>{t('friend.detail.sendMessage')}</Text>
          </TouchableOpacity>
          <TouchableOpacity
            style={[styles.actionBtn, styles.dangerBtnAction]}
            onPress={onDeleteFriend}
          >
            <Text style={styles.actionBtnText}>{t('friend.detail.delete')}</Text>
          </TouchableOpacity>
        </View>
      </ScrollView>
      <ActionSheet
        visible={deleteSheetVisible}
        title={t('friend.detail.delete')}
        options={[
          {
            label: t('friend.detail.deleteOnly'),
            onPress: () => {
              setDeleteSheetVisible(false);
              doDelete(false);
            },
          },
          {
            label: t('friend.detail.deleteWithHistoryAction'),
            onPress: () => {
              setDeleteSheetVisible(false);
              doDelete(true);
            },
            destructive: true,
          },
        ]}
        onCancel={() => setDeleteSheetVisible(false)}
        cancelLabel={t('common.cancel')}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  scrollContent: { paddingBottom: 24 },
  empty: { padding: 24, color: colors.placeholder },
  card: {
    padding: 16,
    backgroundColor: colors.card,
    marginTop: 12,
    marginHorizontal: 16,
    borderRadius: 12,
  },
  cardTopRow: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  cardInfo: {
    flex: 1,
    marginLeft: 12,
  },
  avatar: {
    borderRadius: 10,
  },
  name: { fontSize: 18, fontWeight: '600', color: colors.text },
  userIdText: {
    fontSize: 13,
    color: colors.textSecondary,
    marginTop: 4,
  },
  remarkRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: 4,
  },
  remarkText: {
    fontSize: 13,
    color: colors.textSecondary,
  },
  cardDivider: {
    height: 1,
    backgroundColor: colors.border,
    marginTop: 12,
    marginBottom: 10,
  },
  signature: {
    fontSize: 13,
    color: colors.textSecondary,
  },
  section: {
    backgroundColor: colors.card,
    marginTop: 12,
    paddingHorizontal: 16,
  },
  sectionTitle: {
    fontSize: 14,
    color: colors.textSecondary,
    marginTop: 16,
    marginBottom: 8,
  },
  input: {},
  primaryBtn: {
    marginTop: 12,
    marginBottom: 16,
    paddingVertical: 12,
    backgroundColor: colors.primary,
    borderRadius: 8,
    alignItems: 'center',
  },
  primaryBtnText: { color: colors.card, fontSize: 16 },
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
  actionArea: {
    marginTop: 16,
    paddingHorizontal: 16,
    paddingBottom: 8,
  },
  callRow: {
    flexDirection: 'row',
    marginBottom: 10,
  },
  actionBtn: {
    height: 46,
    borderRadius: 10,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 10,
  },
  halfBtn: {
    flex: 1,
    marginBottom: 0,
  },
  halfBtnLeft: {
    marginRight: 10,
  },
  primaryBtnAction: {
    backgroundColor: colors.primary,
  },
  dangerBtnAction: {
    backgroundColor: colors.danger,
  },
  actionBtnText: {
    color: colors.card,
    fontSize: 16,
    fontWeight: '600',
  },
});
