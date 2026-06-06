/**
 /**
  /**
   /**
    /**
     /**
      * 内容格式：SCAN_URL + "?scan=1&groupId=" + groupId
      * 支持保存到相册
      */
export function GroupQrCodeScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();
  const { groupId } = route.params;
  const qrRef = useRef<{
    toDataURL: (cb: (data: string) => void) => void;
  } | null>(null);
  const [saving, setSaving] = useState(false);
  const [qrValue, setQrValue] = useState(
    `${config.SCAN_URL}?scan=1&groupId=${groupId}`,
  );
  const size = 200;

  useEffect(() => {
    let cancelled = false;
    groupApi
      .generateGroupQrcodeToken(groupId)
      .then(res => {
        if (cancelled) return;
        if (res.code === 200 && res.data?.token) {
          const token = encodeURIComponent(res.data.token);
          setQrValue(
            `${config.SCAN_URL}?joinToken=${token}&joinTokenType=QRCODE`,
          );
        }
      })
      .catch(() => {
        // keep fallback static qr value
      });
    return () => {
      cancelled = true;
    };
  }, [groupId]);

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
      const path = `${
        RNFS.CachesDirectoryPath
      }/group_qrcode_${groupId}_${Date.now()}.png`;
      await RNFS.writeFile(path, base64, 'base64');
      const fileUri = path.startsWith('file: // ') ? path: `file://${path}`


      await CameraRoll.save(fileUri, { type: 'photo' });
      Toast.show(t('group.qrcode.saveSuccess'), { type: 'success' });
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.saveFailed'), {
        type: 'error',
      });
    } finally {
      setSaving(false);
    }
  }, [saving, t, groupId]);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('group.qrcode.title')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.card}>
        <View style={styles.qrWrap}>
          <QRCode
            value={qrValue}
            size={size}
            getRef={c => (qrRef.current = c)}
          />
        </View>
        <Text style={styles.tip}>{t('group.qrcode.tip')}</Text>
      </View>
      <TouchableOpacity
        style={styles.saveBtn}
        onPress={onSave}
        disabled={saving}
      >
        <Text style={styles.saveBtnText}>
          {saving ? t('common.saving') : t('group.qrcode.save')}
        </Text>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  card: {
    alignItems: 'center',
    padding: 24,
    backgroundColor: colors.card,
    marginTop: 12,
    marginHorizontal: 16,
    borderRadius: 12,
  },
  qrWrap: { marginBottom: 16 },
  tip: { fontSize: 14, color: colors.textSecondary },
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
