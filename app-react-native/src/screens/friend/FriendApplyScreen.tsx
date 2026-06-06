export function FriendApplyScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const dispatch = useAppDispatch();
  const me = useAppSelector(s => s.auth.user);
  const { userId, nickName } = route.params;
  const defaultRemark = useMemo(() => {
    const name = me?.nickName || me?.userName;
    if (!name) {
      return '';
    }
    return t('friend.apply.defaultRemark', { name });
  }, [me?.nickName, me?.userName, t]);
  const seededRef = useRef(false);
  const [remark, setRemark] = useState('');
  useEffect(() => {
    if (!seededRef.current && defaultRemark) {
      setRemark(defaultRemark);
      seededRef.current = true;
    }
  }, [defaultRemark]);
  const [submitting, setSubmitting] = useState(false);

  const handleBack = () => {
    navigation.goBack();
  };

  const onApply = async () => {
    if (!userId) {
      Toast.show(t('friend.searchUserError'), { type: 'error' });
      return;
    }
    if (submitting) {
      return;
    }
    setSubmitting(true);
    try {
      const res = await friendApi.sendFriendRequest(
        userId,
        remark.trim() || undefined,
      );
      if (res.code === 200 && res.data) {
        const request = res.data as FriendRequest;
        // 并在待处理时写入本地请求列表
        if (request.status === 1) {
          dispatch(addRequest(request));
          Toast.show(t('friend.apply.waitingVerification'), { type: 'info' });
        } else if (request.status === 2) {
          dispatch(loadFriends());
          Toast.show(t('friend.apply.addSuccess'), { type: 'success' });
        } else {
          Toast.show(t('friend.apply.sent'), { type: 'success' });
        }
        setTimeout(() => navigation.goBack(), 1500);
      } else {
        Toast.show(res.message ?? t('common.sendFailed'), { type: 'error' });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.sendFailed'), {
        type: 'error',
      });
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader title={t('friend.apply.title')} onBack={handleBack} />
      <View style={styles.targetCard}>
        <Text style={styles.targetLabel}>{t('friend.apply.targetLabel')}</Text>
        <Text style={styles.targetName}>
          {nickName || t('friend.detail.defaultName')}
        </Text>
      </View>
      <View style={styles.remarkSection}>
        <Text style={styles.remarkLabel}>{t('friend.apply.reasonLabel')}</Text>
        <FormFieldWithFocusHint
          style={styles.remarkInput}
          value={remark}
          onChangeText={setRemark}
          placeholder={t('friend.apply.reasonPlaceholder')}
          multiline
          maxLength={INPUT_LIMITS.friendRemarkMax}
          ruleText={t('friend.apply.remarkRuleShort', {
            max: INPUT_LIMITS.friendRemarkMax,
          })}
          hintAlign="left"
        />
      </View>
      <View style={[styles.footer, { paddingBottom: insets.bottom + 20 }]}>
        <TouchableOpacity
          style={[styles.submitBtn, submitting && styles.submitBtnDisabled]}
          onPress={onApply}
          disabled={submitting}
        >
          <Text style={styles.submitText}>
            {submitting ? t('common.submitting') : t('friend.apply.sendApply')}
          </Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  targetCard: {
    marginTop: 12,
    paddingHorizontal: 16,
    paddingVertical: 16,
    backgroundColor: colors.card,
  },
  targetLabel: { fontSize: 14, color: colors.textSecondary },
  targetName: {
    marginTop: 6,
    fontSize: 18,
    fontWeight: '600',
    color: colors.text,
  },
  remarkSection: {
    marginTop: 8,
    paddingHorizontal: 16,
    paddingVertical: 12,
    backgroundColor: colors.card,
  },
  remarkLabel: { fontSize: 14, color: colors.textSecondary, marginBottom: 8 },
  remarkInput: {
    minHeight: 100,
    paddingVertical: 8,
    textAlignVertical: 'top',
    backgroundColor: colors.auth.inputBackground,
  },
  footer: {
    marginTop: 'auto',
    paddingHorizontal: 16,
    paddingVertical: 20,
    backgroundColor: colors.card,
  },
  submitBtn: {
    height: 44,
    borderRadius: 22,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
  },
  submitBtnDisabled: {
    backgroundColor: colors.border,
  },
  submitText: { fontSize: 16, color: colors.card, fontWeight: '600' },
});
