const REASON_KEYS: Record<number, string> = {
  1: 'harassment',
  2: 'fraud',
  3: 'badContent',
  99: 'other',
};

export function ComplaintInitiateScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const { type, id, name } = route.params;
  const [complaintType, setComplaintType] = useState<number>(0);
  const [content, setContent] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [submitted, setSubmitted] = useState(false);
  const [typePickerVisible, setTypePickerVisible] = useState(false);

  const complaintTypeText = useMemo(() => {
    const key = REASON_KEYS[complaintType];
    return key
      ? t(`complaintReason.${key}`)
      : t('mine.complaint.initiate.reasonRequired');
  }, [complaintType, t]);

  const handleSubmit = async () => {
    if (!complaintType) {
      Toast.show(t('mine.complaint.initiate.reasonRequired'), { type: 'info' });
      return;
    }
    if (!content.trim()) {
      Toast.show(t('mine.complaint.initiate.contentRequired'), {
        type: 'info',
      });
      return;
    }
    setSubmitting(true);
    try {
      const res = await initiateComplaint({
        targetType: type,
        targetId: id,
        targetName: name,
        type: complaintType,
        content: content.trim(),
      });
      if (res.code === 200) {
        setSubmitted(true);
      } else {
        Toast.show(res.message ?? t('mine.complaint.initiate.failed'), {
          type: 'error',
        });
      }
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('mine.complaint.initiate.failed'),
        { type: 'error' },
      );
    } finally {
      setSubmitting(false);
    }
  };

  if (submitted) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <NavHeader
          title={t('mine.complaint.initiate.title')}
          onBack={() => navigation.goBack()}
        />
        <View style={styles.successWrap}>
          <Text style={styles.successTitle}>
            {t('mine.complaint.initiate.successTitle')}
          </Text>
          <Text style={styles.successTip}>
            {t('mine.complaint.initiate.successTip')}
          </Text>
          <TouchableOpacity
            style={styles.secondaryBtn}
            onPress={() => navigation.navigate('ComplaintHistory')}
          >
            <Text style={styles.secondaryBtnText}>
              {t('mine.complaint.viewMyComplaint')}
            </Text>
          </TouchableOpacity>
          <TouchableOpacity
            style={styles.primaryBtn}
            onPress={() => navigation.goBack()}
          >
            <Text style={styles.primaryBtnText}>
              {t('mine.complaint.initiate.done')}
            </Text>
          </TouchableOpacity>
        </View>
      </View>
    );
  }

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.complaint.initiate.title')}
        onBack={() => navigation.goBack()}
      />
      <ScrollView
        style={styles.body}
        contentContainerStyle={[
          styles.bodyContent,
          { paddingBottom: 32 + insets.bottom },
        ]}
      >
        <View style={styles.section}>
          <Text style={styles.label}>
            {t('mine.complaint.initiate.target')}
          </Text>
          <Text style={styles.value}>{name}</Text>
        </View>
        <View style={styles.section}>
          <Text style={styles.label}>
            {t('mine.complaint.initiate.reason')}
          </Text>
          <TouchableOpacity
            style={styles.selectorRow}
            activeOpacity={0.7}
            onPress={() => setTypePickerVisible(true)}
          >
            <Text
              style={[
                styles.selectorText,
                !complaintType && styles.selectorPlaceholder,
              ]}
            >
              {complaintTypeText}
            </Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>
        </View>
        <View style={styles.section}>
          <Text style={styles.label}>
            {t('mine.complaint.initiate.content')}
          </Text>
          <FormFieldWithFocusHint
            style={styles.textArea}
            value={content}
            onChangeText={setContent}
            placeholder={t('mine.complaint.initiate.contentPlaceholder')}
            multiline
            numberOfLines={4}
            maxLength={INPUT_LIMITS.complaintContentMax}
            ruleText={t('mine.complaint.initiate.contentRuleShort', {
              max: INPUT_LIMITS.complaintContentMax,
            })}
            hintAlign="left"
          />
        </View>
        <TouchableOpacity
          style={[styles.primaryBtn, submitting && styles.primaryBtnDisabled]}
          onPress={handleSubmit}
          disabled={submitting}
        >
          <Text style={styles.primaryBtnText}>
            {submitting
              ? t('mine.complaint.initiate.submitting')
              : t('mine.complaint.initiate.submit')}
          </Text>
        </TouchableOpacity>
      </ScrollView>

      {/* 投诉原因下拉选择 */}
      <Modal
        visible={typePickerVisible}
        transparent
        animationType="fade"
        onRequestClose={() => setTypePickerVisible(false)}
      >
        <Pressable
          style={styles.modalMask}
          onPress={() => setTypePickerVisible(false)}
        >
          <View style={styles.modalContent}>
            <Text style={styles.modalTitle}>
              {t('mine.complaint.initiate.reasonRequired')}
            </Text>
            {COMPLAINT_TYPE.map(item => {
              const selected = item.val === complaintType;
              const reasonKey = REASON_KEYS[item.val];
              return (
                <TouchableOpacity
                  key={item.val}
                  style={[styles.modalItem, selected && styles.modalItemActive]}
                  activeOpacity={0.7}
                  onPress={() => {
                    setComplaintType(item.val);
                    setTypePickerVisible(false);
                  }}
                >
                  <Text
                    style={[
                      styles.modalItemText,
                      selected && styles.modalItemTextActive,
                    ]}
                  >
                    {reasonKey
                      ? t(`complaintReason.${reasonKey}`)
                      : String(item.val)}
                  </Text>
                  {selected ? (
                    <IconFont name="check" size={22} color={colors.primary} />
                  ) : null}
                </TouchableOpacity>
              );
            })}
          </View>
        </Pressable>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  body: { flex: 1 },
  bodyContent: { padding: 16, paddingBottom: 32 },
  section: { marginBottom: 20 },
  label: { fontSize: 14, color: colors.textSecondary, marginBottom: 8 },
  value: { fontSize: 16, color: colors.text },
  selectorRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 12,
    paddingHorizontal: 12,
    backgroundColor: colors.input.surface,
    borderRadius: borderRadius.md,
    borderWidth: 1,
    borderColor: colors.border,
  },
  selectorText: { flex: 1, fontSize: 15, color: colors.text },
  selectorPlaceholder: { color: colors.placeholder },
  selectorArrow: { fontSize: 18, color: colors.placeholder, marginLeft: 8 },
  textArea: {
    minHeight: 100,
    textAlignVertical: 'top',
  },
  primaryBtn: {
    marginTop: 24,
    paddingVertical: 14,
    backgroundColor: colors.primary,
    borderRadius: 8,
    alignItems: 'center',
  },
  primaryBtnDisabled: { opacity: 0.6 },
  primaryBtnText: { color: colors.card, fontSize: 16, fontWeight: '600' },
  successWrap: {
    flex: 1,
    padding: 24,
    justifyContent: 'center',
    alignItems: 'center',
  },
  successTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: colors.text,
    marginBottom: 12,
    textAlign: 'center',
  },
  successTip: {
    fontSize: 14,
    color: colors.textSecondary,
    textAlign: 'center',
    marginBottom: 32,
  },
  secondaryBtn: {
    marginTop: 16,
    paddingVertical: 12,
    paddingHorizontal: 32,
    borderRadius: 999,
    borderWidth: 1,
    borderColor: colors.primary,
    marginBottom: 16,
  },
  secondaryBtnText: { color: colors.primary, fontSize: 15 },
  modalMask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.4)',
    justifyContent: 'flex-end',
  },
  modalContent: {
    backgroundColor: colors.card,
    paddingHorizontal: 16,
    paddingTop: 16,
    paddingBottom: 24,
    borderTopLeftRadius: 12,
    borderTopRightRadius: 12,
  },
  modalTitle: {
    fontSize: 16,
    fontWeight: '600',
    color: colors.text,
    marginBottom: 12,
  },
  modalItem: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 10,
  },
  modalItemActive: {
    borderRadius: 8,
    backgroundColor: colors.primary + '10',
  },
  modalItemText: {
    fontSize: 15,
    color: colors.text,
  },
  modalItemTextActive: {
    color: colors.primary,
    fontWeight: '600',
  },
  modalCheck: {
    fontSize: 16,
    color: colors.primary,
    marginLeft: 8,
  },
});
