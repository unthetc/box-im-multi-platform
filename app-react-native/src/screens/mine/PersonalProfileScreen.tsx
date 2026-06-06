export function PersonalProfileScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation();
  const dispatch = useAppDispatch();
  const user = useAppSelector(s => s.auth.user);

  const [nickName, setNickName] = useState(user?.nickName ?? '');
  const [sex, setSex] = useState<number>(user?.sex ?? 0);
  const [signature, setSignature] = useState(user?.signature ?? '');
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    if (user) {
      setNickName(user.nickName ?? '');
      setSex(user.sex ?? 0);
      setSignature(user.signature ?? '');
    }
  }, [user]);

  const onChangeAvatar = async () => {
    if (!user) return;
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
      const data: Partial<UserInfo> & { id: number } = {
        id: user.id,
        userName: user.userName,
        nickName,
        sex,
        signature,
        headImage: originUrl,
        headImageThumb: thumbUrl,
      };
      const resp = await updateUser(data);
      if (resp.code === 200) {
        const updated: UserInfo = {
          ...user,
          nickName,
          sex,
          signature,
          headImage: originUrl,
          headImageThumb: thumbUrl,
        };
        await setItem(STORAGE_KEYS.USER_INFO, updated);
        dispatch(setUser(updated));
        Toast.show(t('mine.profile.avatarUpdated'), { type: 'success' });
      } else {
        Toast.show(resp.message ?? t('mine.profile.avatarUpdateFailed'), {
          type: 'error',
        });
      }
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('mine.profile.avatarUpdateFailed'),
        { type: 'error' },
      );
    }
  };

  const onSubmit = async () => {
    if (!user) return;
    if (
      !isWithinTrimmedRange(
        nickName,
        INPUT_LIMITS.nickNameMin,
        INPUT_LIMITS.nickNameMax,
      )
    ) {
      Toast.show(t('mine.profile.nicknameLengthInvalid'), { type: 'info' });
      return;
    }
    if (!isWithinTrimmedMax(signature, INPUT_LIMITS.signatureMax)) {
      Toast.show(t('mine.profile.signatureLengthInvalid'), { type: 'info' });
      return;
    }
    setSubmitting(true);
    try {
      const data: Partial<UserInfo> & { id: number } = {
        id: user.id,
        userName: user.userName,
        nickName,
        sex,
        signature,
        headImage: user.headImage,
        headImageThumb: user.headImageThumb,
      };
      const res = await updateUser(data);
      if (res.code === 200) {
        const updated: UserInfo = { ...user, nickName, sex, signature };
        await setItem(STORAGE_KEYS.USER_INFO, updated);
        dispatch(setUser(updated));
        Toast.show(t('mine.profile.updateSuccess'), { type: 'success' });
        navigation.goBack();
      } else {
        Toast.show(res.message ?? t('mine.profile.updateFailed'), {
          type: 'error',
        });
      }
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('mine.profile.updateFailed'),
        { type: 'error' },
      );
    } finally {
      setSubmitting(false);
    }
  };

  const avatarLetter = (
    user?.nickName ||
    user?.userName ||
    t('common.me')
  ).slice(0, 1);
  const avatarUrl = resolveAvatarUrl(user?.headImageThumb || user?.headImage);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.profile.title')}
        onBack={() => navigation.goBack()}
      />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={[
          styles.scrollContent,
          { paddingBottom: 40 + insets.bottom },
        ]}
      >
        <View style={styles.avatarSection}>
          <TouchableOpacity
            style={styles.avatar}
            onPress={onChangeAvatar}
            activeOpacity={0.8}
          >
            <Avatar
              size={72}
              radius={10}
              uri={avatarUrl}
              name={avatarLetter}
              textColor={colors.card}
              backgroundColor={colors.primary}
            />
          </TouchableOpacity>
        </View>

        <View style={styles.formGroup}>
          <View style={[styles.formItem, styles.formItemCenter]}>
            <Text style={styles.label}>{t('mine.profile.username')}</Text>
            <Text style={styles.value}>{user?.userName}</Text>
          </View>

          <View style={styles.formItem}>
            <Text style={[styles.label, styles.labelAdjacentField]}>
              {t('mine.profile.nickname')}
            </Text>
            <FormFieldWithFocusHint
              containerStyle={styles.fieldColumn}
              style={[styles.fieldInput, styles.fieldInputSingle]}
              value={nickName}
              onChangeText={setNickName}
              placeholder={t('mine.profile.nicknamePlaceholder')}
              maxLength={INPUT_LIMITS.nickNameMax}
              ruleText={t('mine.profile.nicknameRuleShort', {
                min: INPUT_LIMITS.nickNameMin,
                max: INPUT_LIMITS.nickNameMax,
              })}
            />
          </View>

          <View style={[styles.formItem, styles.formItemCenter]}>
            <Text style={styles.label}>{t('mine.profile.sex')}</Text>
            <View style={styles.sexRow}>
              <TouchableOpacity
                style={[styles.sexOption, sex === 0 && styles.sexOptionActive]}
                onPress={() => setSex(0)}
              >
                <Text
                  style={[styles.sexText, sex === 0 && styles.sexTextActive]}
                >
                  {t('mine.profile.sexMale')}
                </Text>
              </TouchableOpacity>
              <TouchableOpacity
                style={[styles.sexOption, sex === 1 && styles.sexOptionActive]}
                onPress={() => setSex(1)}
              >
                <Text
                  style={[styles.sexText, sex === 1 && styles.sexTextActive]}
                >
                  {t('mine.profile.sexFemale')}
                </Text>
              </TouchableOpacity>
            </View>
          </View>

          <View style={[styles.formItem, styles.formItemColumn]}>
            <Text style={[styles.label, styles.labelFullWidth]}>
              {t('mine.profile.signature')}
            </Text>
            <FormFieldWithFocusHint
              containerStyle={styles.signatureFieldWrap}
              style={[styles.fieldInput, styles.signatureInput]}
              value={signature}
              onChangeText={setSignature}
              placeholder={t('mine.profile.signaturePlaceholder')}
              maxLength={INPUT_LIMITS.signatureMax}
              multiline
              ruleText={t('mine.profile.signatureRuleShort', {
                max: INPUT_LIMITS.signatureMax,
              })}
              hintAlign="left"
            />
          </View>
        </View>

        {user?.phone ? (
          <View style={styles.formGroup}>
            <View style={[styles.formItem, styles.formItemCenter]}>
              <Text style={styles.label}>{t('mine.profile.phone')}</Text>
              <Text style={styles.value}>{user.phone}</Text>
            </View>
          </View>
        ) : null}

        {user?.email ? (
          <View style={styles.formGroup}>
            <View style={[styles.formItem, styles.formItemCenter]}>
              <Text style={styles.label}>{t('mine.profile.email')}</Text>
              <Text style={styles.value}>{user.email}</Text>
            </View>
          </View>
        ) : null}

        <TouchableOpacity
          style={[styles.submitBtn, submitting && styles.submitBtnDisabled]}
          onPress={onSubmit}
          disabled={submitting}
          activeOpacity={0.7}
        >
          <Text style={styles.submitText}>
            {submitting
              ? t('mine.profile.submitting')
              : t('mine.profile.submit')}
          </Text>
        </TouchableOpacity>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  scrollContent: { paddingBottom: 40 },
  avatarSection: { alignItems: 'center', paddingVertical: 24 },
  avatar: {
    borderRadius: 10,
  },
  formGroup: {
    backgroundColor: colors.card,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.border,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
    marginBottom: 12,
  },
  formItem: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    paddingHorizontal: 20,
    paddingVertical: 10,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  formItemCenter: {
    alignItems: 'center',
  },
  formItemColumn: {
    flexDirection: 'column',
    alignItems: 'stretch',
    paddingVertical: 12,
  },
  label: { fontSize: 16, color: colors.text, width: 80 },
  labelAdjacentField: { paddingTop: 8 },
  labelFullWidth: { width: '100%' as const, marginBottom: 8, paddingTop: 0 },
  value: {
    flex: 1,
    fontSize: 15,
    color: colors.textSecondary,
    textAlign: 'right',
  },
  fieldColumn: {
    flex: 1,
    marginLeft: 8,
    minWidth: 0,
  },
  fieldInput: {
    textAlign: 'left',
    backgroundColor: colors.auth.inputBackground,
    borderColor: colors.border,
  },
  fieldInputSingle: {
    minHeight: 44,
  },
  signatureFieldWrap: {
    width: '100%',
    marginTop: 4,
  },
  sexRow: { flexDirection: 'row', gap: 12 },
  sexOption: {
    paddingHorizontal: 16,
    paddingVertical: 6,
    borderRadius: 16,
    borderWidth: 1,
    borderColor: colors.border,
  },
  sexOptionActive: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  sexText: { fontSize: 14, color: colors.textSecondary },
  sexTextActive: { color: colors.card },
  signatureInput: {
    fontSize: 15,
    color: colors.text,
    minHeight: 100,
    textAlignVertical: 'top',
  },
  submitBtn: {
    marginTop: 12,
    marginHorizontal: 20,
    paddingVertical: 14,
    backgroundColor: colors.primary,
    borderRadius: 10,
    alignItems: 'center',
  },
  submitBtnDisabled: { opacity: 0.6 },
  submitText: { color: colors.card, fontSize: 16, fontWeight: '600' },
});
