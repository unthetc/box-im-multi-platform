export function GroupEditScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const dispatch = useAppDispatch();
  const currentUserId = useAppSelector(s => s.auth.user?.id);
  const { groupId } = route.params;
  const storeGroup = useAppSelector(selectGroupById(groupId));
  const [group, setGroup] = useState<Group | null>(storeGroup ?? null);
  const [name, setName] = useState(storeGroup?.name ?? '');
  const [notice, setNotice] = useState(storeGroup?.notice ?? '');
  const [remarkGroupName, setRemarkGroupName] = useState(
    storeGroup?.remarkGroupName ?? '',
  );
  const [remarkNickName, setRemarkNickName] = useState('');
  const [saving, setSaving] = useState(false);
  const [canEditCore, setCanEditCore] = useState(false);
  const [headImage, setHeadImage] = useState<string | null | undefined>(
    storeGroup?.headImage ?? null,
  );
  const [headImageThumb, setHeadImageThumb] = useState<
    string | null | undefined
  >(storeGroup?.headImageThumb ?? null);

  useEffect(() => {
    const load = async () => {
      let currentGroup: Group | null = storeGroup ?? null;
      if (!storeGroup) {
        const infoRes = await groupApi.getGroupInfo(groupId);
        if (infoRes.code === 200 && infoRes.data) {
          const g = infoRes.data as Group;
          currentGroup = g;
          setGroup(g);
          setName(g.name ?? '');
          setNotice(g.notice ?? '');
          setRemarkGroupName(g.remarkGroupName ?? '');
          setHeadImage(g.headImage ?? null);
          setHeadImageThumb((g as any).headImageThumb ?? null);
        }
      } else {
        currentGroup = storeGroup;
        setGroup(storeGroup);
        setName(storeGroup.name ?? '');
        setNotice(storeGroup.notice ?? '');
        setRemarkGroupName(storeGroup.remarkGroupName ?? '');
        setHeadImage(storeGroup.headImage ?? null);
        setHeadImageThumb((storeGroup as any).headImageThumb ?? null);
      }
      const membersRes = await groupApi.getGroupMembers(groupId);
      if (membersRes.code === 200 && membersRes.data && currentUserId) {
        const me = (membersRes.data as GroupMember[]).find(
          m => m.userId === currentUserId,
        );
        setRemarkNickName(me?.remarkNickName ?? me?.remarkGroupNickName ?? '');
        const ownerId = currentGroup?.ownerId;
        setCanEditCore(ownerId === currentUserId || me?.isManager === true);
      }
    };
    load();
  }, [groupId, storeGroup, currentUserId]);

  const handleBack = () => navigation.goBack();

  const avatarUrl = resolveAvatarUrl(headImageThumb || headImage);

  const onChangeAvatar = async () => {
    const mediaOk = await requestReadMedia('image');
    if (!mediaOk) {
      Toast.show(t('permission.albumRequired'), { type: 'info' });
      return;
    }
    try {
      const path = await openAvatarImage();
      if (!path) return;
      const uri =
        path.startsWith('file: // ') || path.startsWith


          ? path
          : `file: // ${path}`


      const { originUrl, thumbUrl } = await uploadImage(uri, {
        isPermanent: true,
        thumbSize: 200,
      });
      setHeadImage(originUrl);
      setHeadImageThumb(thumbUrl);
      Toast.show(t('group.edit.avatarUpdated'), { type: 'success' });
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('group.edit.uploadFailed'),
        { type: 'error' },
      );
    }
  };

  const onSubmit = async () => {
    const n = name.trim();
    if (!n) {
      Toast.show(t('group.edit.nameRequired'), { type: 'info' });
      return;
    }
    if (
      !isWithinTrimmedRange(
        n,
        INPUT_LIMITS.groupNameMin,
        INPUT_LIMITS.groupNameMax,
      )
    ) {
      Toast.show(t('group.edit.nameLengthInvalid'), { type: 'info' });
      return;
    }
    if (!isWithinTrimmedMax(remarkGroupName, INPUT_LIMITS.groupRemarkMax)) {
      Toast.show(t('group.edit.remarkLengthInvalid'), { type: 'info' });
      return;
    }
    if (!isWithinTrimmedMax(remarkNickName, INPUT_LIMITS.groupNickNameMax)) {
      Toast.show(t('group.edit.myNicknameLengthInvalid'), { type: 'info' });
      return;
    }
    if (!isWithinTrimmedMax(notice, INPUT_LIMITS.groupNoticeMax)) {
      Toast.show(t('group.edit.noticeLengthInvalid'), { type: 'info' });
      return;
    }
    setSaving(true);
    try {
      const res = await groupApi.modifyGroup(
        groupId,
        n,
        notice.trim() || undefined,
        headImage ?? null,
        headImageThumb ?? null,
        remarkGroupName.trim() || null,
        remarkNickName.trim() || null,
      );
      if (res.code === 200) {
        const serverGroup = res.data as Group | undefined;
        const merged: Group = serverGroup
          ? { ...(group ?? (storeGroup as Group)), ...serverGroup, id: groupId }
          : ({
              ...(group ?? (storeGroup as Group)),
              id: groupId,
              name: n,
              notice: notice.trim() || null,
              remarkGroupName: remarkGroupName.trim() || null,
              headImage: headImage ?? null,
              headImageThumb: headImageThumb ?? null,
            } as Group);
        dispatch(updateGroup(merged));
        setGroup(merged);
        if (serverGroup) {
          setHeadImage(serverGroup.headImage ?? null);
          setHeadImageThumb((serverGroup as any).headImageThumb ?? null);
        }
        dispatch(
          syncChatFromGroup({
            groupId,
            name: merged.name ?? n,
            remarkGroupName: merged.remarkGroupName ?? null,
            headImage: merged.headImage ?? null,
            headImageThumb: (merged as any).headImageThumb ?? null,
          }),
        );
        Toast.show(t('group.edit.success'), { type: 'success' });
        navigation.goBack();
      } else {
        Toast.show(res.message ?? t('common.failed'), { type: 'error' });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.failed'), {
        type: 'error',
      });
    } finally {
      setSaving(false);
    }
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader title={t('group.edit.title')} onBack={handleBack} />
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={[
          styles.content,
          { paddingBottom: 30 + insets.bottom },
        ]}
      >
        <View style={[styles.avatarCard, styles.cardShadow]}>
          <Text style={styles.cardTitle}>{t('group.edit.avatar')}</Text>
          <TouchableOpacity
            style={[styles.avatar, !canEditCore && styles.avatarDisabled]}
            onPress={onChangeAvatar}
            disabled={!canEditCore}
            activeOpacity={0.8}
          >
            <Avatar
              size={84}
              radius={14}
              uri={avatarUrl}
              name={group?.name || t('group.list.defaultName')}
              textColor={colors.card}
              backgroundColor={colors.primary}
            />
          </TouchableOpacity>
          <Text style={styles.avatarTip}>
            {canEditCore
              ? t('group.edit.avatar')
              : t('group.detail.owner')}
          </Text>
        </View>

        <View style={[styles.section, styles.cardShadow]}>
          <Text style={styles.cardTitle}>{t('group.edit.name')}</Text>
          <FormFieldWithFocusHint
            style={[styles.input, !canEditCore && styles.inputDisabled]}
            value={name}
            onChangeText={setName}
            placeholder={t('group.edit.namePlaceholder')}
            maxLength={INPUT_LIMITS.groupNameMax}
            editable={canEditCore}
            ruleText={t('group.edit.nameRuleShort', {
              min: INPUT_LIMITS.groupNameMin,
              max: INPUT_LIMITS.groupNameMax,
            })}
          />
        </View>

        <View style={[styles.section, styles.cardShadow]}>
          <Text style={styles.cardTitle}>{t('group.edit.notice')}</Text>
          <FormFieldWithFocusHint
            style={[
              styles.input,
              styles.noticeInput,
              !canEditCore && styles.inputDisabled,
            ]}
            value={notice}
            onChangeText={setNotice}
            placeholder={t('group.edit.noticePlaceholder')}
            multiline
            maxLength={INPUT_LIMITS.groupNoticeMax}
            editable={canEditCore}
            ruleText={t('group.edit.noticeRuleShort', {
              max: INPUT_LIMITS.groupNoticeMax,
            })}
            hintAlign="left"
          />
        </View>

        <View style={[styles.section, styles.cardShadow]}>
          <Text style={styles.cardTitle}>{t('group.edit.remark')}</Text>
          <FormFieldWithFocusHint
            style={styles.input}
            value={remarkGroupName}
            onChangeText={setRemarkGroupName}
            placeholder={name || t('group.edit.remarkPlaceholder')}
            maxLength={INPUT_LIMITS.groupRemarkMax}
            ruleText={t('group.edit.remarkRuleShort', {
              max: INPUT_LIMITS.groupRemarkMax,
            })}
          />
        </View>

        <View style={[styles.section, styles.cardShadow]}>
          <Text style={styles.cardTitle}>{t('group.edit.myNickname')}</Text>
          <FormFieldWithFocusHint
            style={styles.input}
            value={remarkNickName}
            onChangeText={setRemarkNickName}
            placeholder={t('group.edit.myNicknamePlaceholder')}
            maxLength={INPUT_LIMITS.groupNickNameMax}
            ruleText={t('group.edit.myNicknameRuleShort', {
              max: INPUT_LIMITS.groupNickNameMax,
            })}
          />
        </View>
        <TouchableOpacity
          style={[styles.submitBtn, saving && styles.submitBtnDisabled]}
          onPress={onSubmit}
          disabled={saving}
          activeOpacity={0.7}
        >
          <Text style={styles.submitText}>
            {saving ? t('group.edit.submitting') : t('group.edit.save')}
          </Text>
        </TouchableOpacity>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  content: { paddingHorizontal: 16, paddingTop: 16, paddingBottom: 30 },
  cardShadow: {
    shadowColor: '#000',
    shadowOpacity: 0.06,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 4 },
    elevation: 2,
  },
  avatarCard: {
    backgroundColor: colors.card,
    borderRadius: 14,
    paddingHorizontal: 16,
    paddingVertical: 18,
    marginBottom: 12,
    alignItems: 'center',
  },
  section: {
    backgroundColor: colors.card,
    borderRadius: 14,
    paddingHorizontal: 16,
    paddingVertical: 14,
    marginBottom: 12,
  },
  cardTitle: { fontSize: 14, color: colors.textSecondary, marginBottom: 8 },
  avatar: {
    borderRadius: 12,
    alignSelf: 'center',
  },
  avatarDisabled: {
    opacity: 0.6,
  },
  avatarTip: {
    marginTop: 8,
    fontSize: 12,
    color: colors.placeholder,
  },
  input: {},
  inputDisabled: {
    opacity: 0.75,
  },
  noticeInput: {
    minHeight: 110,
    textAlignVertical: 'top',
  },
  submitBtn: {
    marginTop: 12,
    paddingVertical: 15,
    borderRadius: 12,
    backgroundColor: colors.primary,
    alignItems: 'center',
  },
  submitBtnDisabled: { opacity: 0.7 },
  submitText: { color: colors.card, fontSize: 16, fontWeight: '600' },
});
