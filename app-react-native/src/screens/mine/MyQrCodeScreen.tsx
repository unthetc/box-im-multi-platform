export function MyQrCodeScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation();
  const user = useAppSelector(s => s.auth.user);
  const qrRef = useRef<{
    toDataURL: (cb: (data: string) => void) => void;
  } | null>(null);
  const [saving, setSaving] = useState(false);
  const avatarUrl = resolveAvatarUrl(
    (user as any)?.headImageThumb || user?.headImage,
  );

  const qrValue = `${config.SCAN_URL}?scan=1&userId=${user?.id ?? 0}`;

  const onSave = useCallback(async () => {
    if (!qrRef.current || saving) return;
    const hasPermission = await requestSaveToAlbum();
    if (!hasPermission) {
      Toast.show(t('permission.albumMessage'), { type: 'error' });
      return;
    }
    setSaving(true);
    try {
      const qrInstance = qrRef.current;
      const base64 = await Promise.race<string>([
        new Promise<string>((resolve, reject) => {
          qrInstance?.toDataURL((data: string) => {
            if (data) {
              const raw = data.replace(/^data:image\/\w+;base64,/, '');
              resolve(raw);
            } else {
              reject(new Error('QR toDataURL failed'));
            }
          });
        }),
        new Promise<string>((_, reject) =>
          setTimeout(() => reject(new Error('QR toDataURL timeout')), 4000),
        ),
      ]);
      const path = `${RNFS.CachesDirectoryPath}/my_qrcode_${Date.now()}.png`;
      await RNFS.writeFile(path, base64, 'base64');
      const fileUri = path.startsWith('file: // ') ? path: `file://${path}`


      await CameraRoll.save(fileUri, { type: 'photo' });
      Toast.show(t('mine.qrcode.saveSuccess'), { type: 'success' });
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.saveFailed'), {
        type: 'error',
      });
    } finally {
      setSaving(false);
    }
  }, [saving, t]);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('mine.qrcode.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.body}>
        <View style={styles.card}>
          <View style={styles.userRow}>
            <Avatar
              size={48}
              radius={10}
              uri={avatarUrl}
              name={user?.nickName || user?.userName || t('common.me')}
              style={styles.avatar}
              textColor={colors.card}
              backgroundColor={colors.primary}
            />
            <View style={styles.userInfo}>
              <View style={styles.nickRow}>
                <Text style={styles.nickName}>{user?.nickName ?? ''}</Text>
                {user?.sex === 0 ? (
                  <Text style={styles.sexMale}>♂</Text>
                ) : user?.sex === 1 ? (
                  <Text style={styles.sexFemale}>♀</Text>
                ) : null}
              </View>
              <Text style={styles.userId}>ID: {user?.userName ?? ''}</Text>
            </View>
          </View>
          <View style={styles.qrWrap}>
            <QRCode
              value={qrValue}
              size={200}
              getRef={c => (qrRef.current = c)}
            />
          </View>
          <Text style={styles.tip}>{t('mine.qrcode.tip')}</Text>
        </View>
        <TouchableOpacity
          style={styles.saveBtn}
          onPress={onSave}
          disabled={saving}
        >
          <Text style={styles.saveBtnText}>
            {saving ? t('common.saving') : t('mine.qrcode.save')}
          </Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  body: {
    flex: 1,
    justifyContent: 'flex-start',
    alignItems: 'center',
    paddingHorizontal: 24,
    paddingTop: 16,
    paddingBottom: 24,
  },
  card: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 24,
    width: '100%',
    alignItems: 'center',
  },
  userRow: {
    flexDirection: 'row',
    alignItems: 'center',
    width: '100%',
    marginBottom: 20,
  },
  avatar: {
    marginRight: 12,
  },
  userInfo: { flex: 1 },
  nickRow: { flexDirection: 'row', alignItems: 'center' },
  nickName: { fontSize: 18, fontWeight: '600', color: colors.text },
  sexMale: { fontSize: 14, color: colors.primary, marginLeft: 6 },
  sexFemale: { fontSize: 14, color: colors.primary, marginLeft: 6 },
  userId: { fontSize: 13, color: colors.placeholder, marginTop: 2 },
  qrWrap: {
    padding: 16,
    backgroundColor: colors.card,
    borderRadius: 12,
    marginBottom: 16,
  },
  tip: { fontSize: 13, color: colors.textSecondary },
  saveBtn: {
    marginTop: 24,
    paddingVertical: 12,
    paddingHorizontal: 24,
    backgroundColor: colors.primary,
    borderRadius: 8,
    alignSelf: 'center',
  },
  saveBtnText: { fontSize: 16, color: '#fff', fontWeight: '600' },
});
