/**
 /**
  /**
   /**
    /**
     /**
      * - scan=1&userId=xx -> 好友申请页
      * - scan=1&groupId=xx -> 群详情页
      * - 其他 http URL -> 外部浏览器
      * - 非 http 文本 -> 弹窗显示内容
      */
function getQueryParams(url: string): Record<string, string> {
  const i = url.indexOf('?');
  if (i < 0) return {};
  const params: Record<string, string> = {};
  const search = url.slice(i + 1);
  search.split('&').forEach(pair => {
    const [key, val] = pair
      .split('=')
      .map(s => decodeURIComponent(s.replace(/\+/g, ' ')));
    if (key) params[key] = val ?? '';
  });
  return params;
}

function isHttpUrl(val: string): boolean {
  return /^https?:\/\ // i.test)


}

export function ScanScreen() {
  const insets = useSafeAreaInsets();
  const navigation = useNavigation();
  const { t } = useTranslation();
  const { hasPermission, requestPermission } = useCameraPermission();
  const device = useCameraDevice('back');
  const [permissionRequesting, setPermissionRequesting] = useState(false);
  const lastScannedRef = useRef<string | null>(null);
  const lastScannedTimeRef = useRef(0);

  const handleScanResult = useCallback(
    (val: string) => {
      const now = Date.now();
      if (
        lastScannedRef.current === val &&
        now - lastScannedTimeRef.current < 2500
      ) {
        return;
      }
      lastScannedRef.current = val;
      lastScannedTimeRef.current = now;

      // 登录二维码 JSON
      try {
        const qrData = JSON.parse(val) as Record<string, unknown>;
        if (qrData && typeof qrData === 'object') {
        if (qrData.type === 'login' && qrData.qrCode) {
          navigation.navigate('QrLoginConfirm' as never, {
            code: String(qrData.qrCode),
          } as never);
          return;
        }
        if (qrData.qrLoginCode) {
          navigation.navigate('QrLoginConfirm' as never, {
            code: String(qrData.qrLoginCode),
          } as never);
          return;
        }
        const jt = qrData.joinToken ?? qrData.token;
        const jtt = qrData.joinTokenType ?? qrData.joinType;
        if (jt && jtt) {
          const joinType = String(jtt).toUpperCase();
          if (joinType === 'QRCODE' || joinType === 'CARD') {
            const tabNav = navigation.getParent() as
              | { navigate: (name: string, params?: object) => void }
              | undefined;
            groupApi
              .joinByToken({
                token: String(jt),
                type: joinType,
              })
              .then(res => {
                if (res.code === 200 && res.data?.id) {
                  navigation.goBack();
                  tabNav?.navigate('Group', {
                    screen: 'GroupDetail',
                    params: { groupId: res.data.id },
                  });
                } else {
                  Toast.show(res.message ?? t('common.operationFailed'), {
                    type: 'error',
                  });
                }
              })
              .catch(() => {
                Toast.show(t('common.operationFailed'), { type: 'error' });
              });
            return;
          }
        }
        }
      } catch {
        // 非 JSON，继续
      }

      if (!isHttpUrl(val)) {
        Alert.alert(t('chat.list.scanResultTitle'), val, [
          { text: t('common.confirm'), style: 'default' },
        ]);
        return;
      }

      const params = getQueryParams(val);
      // Scan 在 ChatStack 内，父级是 MainTab，用一层 getParent 即可
      const tabNav = navigation.getParent() as
        | { navigate: (name: string, params?: object) => void }
        | undefined;

      if (params.qrLoginCode) {
        navigation.navigate('QrLoginConfirm' as never, {
          code: String(params.qrLoginCode),
        } as never);
        return;
      }

      if (params.joinToken && params.joinTokenType) {
        const joinType = String(params.joinTokenType).toUpperCase();
        if (joinType === 'QRCODE' || joinType === 'CARD') {
          groupApi
            .joinByToken({
              token: String(params.joinToken),
              type: joinType,
            })
            .then(res => {
              if (res.code === 200 && res.data?.id) {
                navigation.goBack();
                tabNav?.navigate('Group', {
                  screen: 'GroupDetail',
                  params: { groupId: res.data.id },
                });
              } else {
                Toast.show(res.message ?? t('common.operationFailed'), {
                  type: 'error',
                });
              }
            })
            .catch(() => {
              Toast.show(t('common.operationFailed'), { type: 'error' });
            });
          return;
        }
      }

      // 个人二维码：scan=1&userId=xx -> 好友详情页
      if (params.scan === '1' && params.userId) {
        const userId = parseInt(params.userId, 10);
        if (!Number.isNaN(userId)) {
          navigation.goBack();
          tabNav?.navigate('Friend', {
            screen: 'FriendDetail',
            params: { friendId: userId },
          });
          return;
        }
      }

      // 群二维码：scan=1&groupId=xx -> 群详情页
      if (params.scan === '1' && params.groupId) {
        const groupId = parseInt(params.groupId, 10);
        if (!Number.isNaN(groupId)) {
          navigation.goBack();
          tabNav?.navigate('Group', {
            screen: 'GroupDetail',
            params: { groupId },
          });
          return;
        }
      }

      // 其他 http URL：用系统浏览器打开
      Linking.openURL(val).catch(() => {
        Toast.show(t('common.operationFailed'), { type: 'error' });
      });
    },
    [navigation, t],
  );

  const codeScanner = useCodeScanner({
    codeTypes: ['qr'],
    onCodeScanned: codes => {
      const code = codes[0];
      if (code?.value) handleScanResult(code.value);
    },
  });

  const onRequestPermission = useCallback(async () => {
    setPermissionRequesting(true);
    const granted = await requestPermission();
    setPermissionRequesting(false);
    if (!granted) {
      Toast.show(t('chat.list.scanNoPermission'), { type: 'error' });
    }
  }, [requestPermission, t]);

  if (!hasPermission) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <View style={styles.fallbackHeader}>
          <TouchableOpacity
            style={styles.fallbackBackBtn}
            onPress={() => navigation.goBack()}
          >
            <BackIcon size={24} color={colors.primary} />
          </TouchableOpacity>
          <Text style={styles.fallbackTitle} numberOfLines={2}>
            {t('chat.list.scan')}
          </Text>
        </View>
        <View style={styles.placeholderWrap}>
          <Text style={styles.placeholderText}>
            {t('chat.list.scanNoPermission')}
          </Text>
          <TouchableOpacity
            style={styles.permissionBtn}
            onPress={onRequestPermission}
            disabled={permissionRequesting}
          >
            {permissionRequesting ? (
              <ActivityIndicator size="small" color={colors.primary} />
            ) : (
              <Text style={styles.permissionBtnText}>
                {t('common.confirm')}
              </Text>
            )}
          </TouchableOpacity>
        </View>
      </View>
    );
  }

  if (device == null) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <View style={styles.fallbackHeader}>
          <TouchableOpacity
            style={styles.fallbackBackBtn}
            onPress={() => navigation.goBack()}
          >
            <BackIcon size={24} color={colors.primary} />
          </TouchableOpacity>
          <Text style={styles.fallbackTitle} numberOfLines={2}>
            {t('chat.list.scan')}
          </Text>
        </View>
        <View style={styles.placeholderWrap}>
          <Text style={styles.placeholderText}>
            {t('chat.list.scanNoDevice')}
          </Text>
        </View>
      </View>
    );
  }

  return (
    <View style={styles.container}>
      <StatusBar barStyle="light-content" translucent backgroundColor="transparent" />
      <Camera
        style={StyleSheet.absoluteFill}
        device={device}
        isActive={true}
        codeScanner={codeScanner}
      />
      <View style={[styles.scanHeader, { paddingTop: insets.top + 8 }]}>
        <TouchableOpacity
          style={styles.scanBackBtn}
          onPress={() => navigation.goBack()}
          hitSlop={{ top: 12, bottom: 12, left: 12, right: 12 }}
        >
          <BackIcon size={24} color="#fff" />
        </TouchableOpacity>
        <Text style={styles.scanTitle} numberOfLines={2}>
          {t('chat.list.scan')}
        </Text>
        <View style={styles.scanRightPlaceholder} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  fallbackHeader: {
    minHeight: 52,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
    paddingVertical: 6,
  },
  fallbackBackBtn: {
    position: 'absolute',
    left: 8,
    top: 0,
    bottom: 0,
    minWidth: 44,
    justifyContent: 'center',
    paddingHorizontal: 8,
  },
  fallbackTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: colors.text,
    flex: 1,
    marginHorizontal: 40,
    textAlign: 'center',
    lineHeight: 24,
  },
  placeholderWrap: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: 24,
  },
  placeholderText: {
    fontSize: 15,
    color: colors.textSecondary,
    textAlign: 'center',
  },
  permissionBtn: {
    marginTop: 16,
    paddingVertical: 10,
    paddingHorizontal: 20,
    backgroundColor: colors.primary,
    borderRadius: 8,
    minWidth: 120,
    alignItems: 'center',
  },
  permissionBtnText: {
    fontSize: 16,
    color: '#fff',
    fontWeight: '500',
  },
  cameraWrap: {
    flex: 1,
    position: 'relative',
  },
  scanHeader: {
    position: 'absolute',
    left: 0,
    right: 0,
    top: 0,
    minHeight: 56,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 12,
    backgroundColor: 'rgba(0,0,0,0.25)',
  },
  scanBackBtn: {
    minWidth: 44,
    height: 44,
    justifyContent: 'center',
    alignItems: 'flex-start',
    paddingHorizontal: 8,
  },
  scanTitle: {
    flex: 1,
    marginHorizontal: 8,
    fontSize: 17,
    fontWeight: '600',
    color: '#fff',
    textAlign: 'center',
    lineHeight: 22,
  },
  scanRightPlaceholder: {
    width: 44,
    height: 44,
  },
});
