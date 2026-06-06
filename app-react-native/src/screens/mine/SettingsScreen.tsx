const KEYS = {
  MANUAL_APPROVE: 'boxim_manual_approve',
  AUDIO_TIP: 'boxim_audio_tip',
};

export function SettingsScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const [manualApprove, setManualApprove] = useState(true);
  const [audioTip, setAudioTip] = useState(true);

  useEffect(() => {
    (async () => {
      const ma = await AsyncStorage.getItem(KEYS.MANUAL_APPROVE);
      if (ma !== null) setManualApprove(ma === 'true');
      const at = await AsyncStorage.getItem(KEYS.AUDIO_TIP);
      if (at !== null) setAudioTip(at === 'true');
    })();
  }, []);

  const toggleManualApprove = async (val: boolean) => {
    setManualApprove(val);
    await AsyncStorage.setItem(KEYS.MANUAL_APPROVE, String(val));
  };

  const toggleAudioTip = async (val: boolean) => {
    setAudioTip(val);
    await AsyncStorage.setItem(KEYS.AUDIO_TIP, String(val));
    invalidateMessageTipSoundCache();
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.settings.title')}
        onBack={() => navigation.goBack()}
      />
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={[
          styles.scrollContent,
          { paddingBottom: 40 + insets.bottom },
        ]}
      >
        <View style={styles.section}>
          <TouchableOpacity
            style={styles.row}
            onPress={() => navigation.navigate('TeenagerMode')}
          >
            <Text style={styles.rowText}>
              {t('mine.settings.teenagerMode')}
            </Text>
            <IconFont name="chevron-right" size={20} color={colors.border} />
          </TouchableOpacity>

          <View style={styles.row}>
            <Text style={styles.rowText}>
              {t('mine.settings.friendVerification')}
            </Text>
            <Switch
              value={manualApprove}
              onValueChange={toggleManualApprove}
              trackColor={{ false: colors.border, true: colors.primary }}
              thumbColor={colors.card}
            />
          </View>

          <View style={[styles.row, styles.rowLast]}>
            <Text style={styles.rowText}>
              {t('mine.settings.messageSound')}
            </Text>
            <Switch
              value={audioTip}
              onValueChange={toggleAudioTip}
              trackColor={{ false: colors.border, true: colors.primary }}
              thumbColor={colors.card}
            />
          </View>
        </View>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  scrollContent: { paddingBottom: 40 },
  section: {
    backgroundColor: colors.card,
    marginTop: 12,
    borderRadius: 12,
    marginHorizontal: 16,
    overflow: 'hidden',
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingVertical: 14,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  rowLast: { borderBottomWidth: 0 },
  rowText: { fontSize: 16, color: colors.text },
  arrow: { fontSize: 22, color: colors.textSecondary },
});
