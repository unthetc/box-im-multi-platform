interface MenuItemProps {
  icon: IconFontName;
  iconBg: string;
  iconColor?: string;
  label: string;
  onPress: () => void;
  isLast?: boolean;
}

function MenuItem({
  icon,
  iconBg,
  iconColor,
  label,
  onPress,
  isLast,
}: MenuItemProps) {
  return (
    <TouchableOpacity
      activeOpacity={0.6}
      style={[styles.menuItem, isLast && styles.menuItemLast]}
      onPress={onPress}
    >
      <View style={styles.menuLeft}>
        <View style={[styles.menuIconWrap, { backgroundColor: iconBg }]}>
          <IconFont name={icon} size={18} color={iconColor ?? colors.text} />
        </View>
        <Text style={styles.menuLabel}>{label}</Text>
      </View>
      <IconFont name="chevron-right" size={20} color={colors.border} />
    </TouchableOpacity>
  );
}

export function MineScreen() {
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const tabNav = navigation.getParent() as
    | BottomTabNavigationProp<MainTabParamList>
    | undefined;
  const user = useAppSelector(s => s.auth.user);
  const dispatch = useAppDispatch();
  const { t, i18n } = useTranslation();
  const currentLang =
    i18n.language && i18n.language.startsWith('en') ? 'en' : 'zh';

  const avatarUrl = resolveAvatarUrl(
    (user as any)?.headImageThumb || user?.headImage,
  );

  const handleLogout = () => {
    ConfirmModal.show({
      title: t('mine.home.logout'),
      message: t('mine.home.logoutConfirm'),
      cancelText: t('common.cancel'),
      confirmText: t('common.confirm'),
      danger: true,
      onConfirm: () => dispatch(logout()),
    });
  };

  return (
    <ScrollView
      style={[styles.container, { paddingTop: insets.top }]}
      contentContainerStyle={[
        styles.content,
        { paddingBottom: 40 + insets.bottom },
      ]}
    >
      {/* 用户信息卡片 */}
      <TouchableOpacity
        activeOpacity={0.8}
        style={styles.userCard}
        onPress={() => navigation.navigate('PersonalProfile')}
      >
        <View style={styles.userRow}>
          <Avatar
            size={72}
            radius={10}
            uri={avatarUrl}
            name={user?.nickName || user?.userName || t('common.me')}
            style={styles.avatar}
          />
          <View style={styles.userInfo}>
            <View style={styles.nickRow}>
              <Text style={styles.nickName} numberOfLines={1}>
                {user?.nickName || user?.userName || t('mine.home.notLoggedIn')}
              </Text>
              {user?.sex === 0 ? (
                <View
                  style={[
                    styles.sexBadge,
                    { backgroundColor: 'rgba(24,144,255,0.1)' },
                  ]}
                >
                  <Text style={{ fontSize: 12, color: colors.primary }}>♂</Text>
                </View>
              ) : user?.sex === 1 ? (
                <View
                  style={[
                    styles.sexBadge,
                    { backgroundColor: 'rgba(235,47,150,0.1)' },
                  ]}
                >
                  <Text style={{ fontSize: 12, color: colors.primary }}>♀</Text>
                </View>
              ) : null}
            </View>
            <Text style={styles.userId}>ID: {user?.userName ?? ''}</Text>
          </View>
          <View style={styles.userRight}>
            <TouchableOpacity
              onPress={() => navigation.navigate('MyQrCode')}
              hitSlop={{ top: 8, bottom: 8, left: 8, right: 8 }}
            >
              <IconFont name="qrcode" size={22} color={colors.textSecondary} />
            </TouchableOpacity>
            <IconFont
              name="chevron-right"
              size={20}
              color={colors.border}
              style={styles.chevron}
            />
          </View>
        </View>
        {user?.signature ? (
          <>
            <View style={styles.divider} />
            <Text style={styles.signature} numberOfLines={2}>
              {user.signature}
            </Text>
          </>
        ) : null}
      </TouchableOpacity>

      {/* 菜单组1: 个人资料、账号安全 */}
      <View style={styles.menuGroup}>
        <MenuItem
          icon="personal-info"
          iconBg="rgba(62,69,215,0.1)"
          iconColor={colors.primary}
          label={t('mine.home.personalProfile')}
          onPress={() => navigation.navigate('PersonalProfile')}
        />
        <MenuItem
          icon="security"
          iconBg="rgba(82,196,26,0.1)"
          iconColor="#52c41a"
          label={t('mine.home.accountSecurity')}
          onPress={() => navigation.navigate('AccountSecurity')}
        />
        <MenuItem
          icon="star"
          iconBg="rgba(250,173,20,0.15)"
          iconColor="#faad14"
          label={t('mine.home.myFavorites')}
          onPress={() => {
            tabNav?.navigate('Chat', { screen: 'FavoriteCenter' });
          }}
          isLast
        />
      </View>

      {/* 菜单组2: 通用设置、我的投诉 */}
      <View style={styles.menuGroup}>
        <MenuItem
          icon="settings"
          iconBg="rgba(114,46,209,0.1)"
          iconColor="#722ed1"
          label={t('mine.home.settings')}
          onPress={() => navigation.navigate('Settings')}
        />
        <MenuItem
          icon="complaint"
          iconBg="rgba(250,140,22,0.1)"
          iconColor="#fa8c16"
          label={t('mine.home.complaint')}
          onPress={() => navigation.navigate('ComplaintHistory')}
          isLast
        />
      </View>

      {/* 语言切换 */}
      <View style={styles.menuGroup}>
        <View style={styles.menuItem}>
          <View style={styles.menuLeft}>
            <View
              style={[
                styles.menuIconWrap,
                { backgroundColor: 'rgba(24,144,255,0.1)' },
              ]}
            >
              <IconFont name="globe" size={18} color={colors.primary} />
            </View>
            <Text style={styles.menuLabel}>{t('mine.languageTitle')}</Text>
          </View>
          <View style={styles.languageButtons}>
            <TouchableOpacity
              style={[
                styles.languageBtn,
                currentLang === 'zh' && styles.languageBtnActive,
              ]}
              onPress={() => i18n.changeLanguage('zh')}
            >
              <Text
                style={[
                  styles.languageBtnText,
                  currentLang === 'zh' && styles.languageBtnTextActive,
                ]}
              >
                {t('mine.languageChinese')}
              </Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[
                styles.languageBtn,
                currentLang === 'en' && styles.languageBtnActive,
              ]}
              onPress={() => i18n.changeLanguage('en')}
            >
              <Text
                style={[
                  styles.languageBtnText,
                  currentLang === 'en' && styles.languageBtnTextActive,
                ]}
              >
                {t('mine.languageEnglish')}
              </Text>
            </TouchableOpacity>
          </View>
        </View>
      </View>

      {/* 菜单组3: 关于我们 */}
      <View style={styles.menuGroup}>
        <MenuItem
          icon="about"
          iconBg="rgba(19,194,194,0.1)"
          iconColor="#13c2c2"
          label={t('mine.home.about')}
          onPress={() => navigation.navigate('About')}
          isLast
        />
      </View>

      {/* 退出登录 */}
      <TouchableOpacity
        activeOpacity={0.7}
        style={styles.logoutBtn}
        onPress={handleLogout}
      >
        <Text style={styles.logoutText}>{t('mine.home.logout')}</Text>
      </TouchableOpacity>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  content: { padding: 16, paddingBottom: 40 },

  userCard: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 20,
    marginBottom: 12,
  },
  userRow: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  avatar: {
    borderRadius: 10,
    borderWidth: 2,
    borderColor: 'rgba(62,69,215,0.2)',
  },
  userInfo: { flex: 1, marginLeft: 16 },
  nickRow: { flexDirection: 'row', alignItems: 'center' },
  nickName: {
    fontSize: 20,
    fontWeight: '700',
    color: colors.text,
    maxWidth: '70%',
  },
  sexBadge: {
    width: 20,
    height: 20,
    borderRadius: 10,
    justifyContent: 'center',
    alignItems: 'center',
    marginLeft: 6,
  },
  userId: { fontSize: 13, color: colors.placeholder, marginTop: 4 },
  userRight: { alignItems: 'center', gap: 4 },
  chevron: { marginTop: 4 },
  divider: {
    height: StyleSheet.hairlineWidth,
    backgroundColor: colors.border,
    marginTop: 16,
    marginBottom: 12,
  },
  signature: { fontSize: 13, color: colors.textSecondary, lineHeight: 18 },

  menuGroup: {
    backgroundColor: colors.card,
    borderRadius: 12,
    marginBottom: 12,
    overflow: 'hidden',
  },
  menuItem: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingVertical: 14,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  menuItemLast: { borderBottomWidth: 0 },
  menuLeft: { flexDirection: 'row', alignItems: 'center' },
  menuIconWrap: {
    width: 32,
    height: 32,
    borderRadius: 8,
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 12,
  },
  menuLabel: { fontSize: 16, color: colors.text },
  languageButtons: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  languageBtn: {
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: colors.border,
    marginLeft: 8,
  },
  languageBtnActive: {
    backgroundColor: 'rgba(24,144,255,0.1)',
    borderColor: colors.primary,
  },
  languageBtnText: {
    fontSize: 13,
    color: colors.textSecondary,
  },
  languageBtnTextActive: {
    color: colors.primary,
    fontWeight: '500',
  },

  logoutBtn: {
    backgroundColor: colors.card,
    borderRadius: 12,
    paddingVertical: 16,
    alignItems: 'center',
    marginTop: 4,
  },
  logoutText: { color: colors.danger, fontSize: 16, fontWeight: '500' },
});
