const Tab = createBottomTabNavigator<MainTabParamList>();
const TAB_BAR_BASE_HEIGHT = 56;
const TAB_BAR_MIN_BOTTOM_PADDING = 4;

function shouldHideTabBar(route: {
  name: string;
  state?: { routes?: { name: string }[]; index?: number };
}): boolean {
  const routeName = getFocusedRouteNameFromRoute(route);
  if (!routeName) return false;
  if (route.name === 'Chat') {
    return routeName !== 'ChatList';
  }
  if (route.name === 'Friend') return routeName !== 'FriendList';
  if (route.name === 'Group') return routeName !== 'GroupList';
  if (route.name === 'Mine') return routeName !== 'MineHome';
  return false;
}

export function MainTab() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const totalUnread = useAppSelector(selectTotalUnreadCount);
  const friendRequestCount = useAppSelector(selectFriendRequestCount);
  const tabBarBottomPadding = Math.max(
    insets.bottom,
    TAB_BAR_MIN_BOTTOM_PADDING,
  );
  const tabBarStyle = {
    ...styles.tabBar,
    height: TAB_BAR_BASE_HEIGHT + tabBarBottomPadding,
    paddingBottom: tabBarBottomPadding,
  };

  return (
    <Tab.Navigator
      screenOptions={({ route }) => ({
        headerShown: false,
        tabBarActiveTintColor: colors.primary,
        tabBarInactiveTintColor: colors.textSecondary,
        tabBarStyle: shouldHideTabBar(route)
          ? { ...styles.tabBar, display: 'none' as const }
          : tabBarStyle,
        tabBarLabelStyle: styles.tabLabel,
        tabBarButton: props => (
          <Pressable
            {...(props as object)}
            android_ripple={{ color: 'transparent' }}
            style={({ pressed }) => [
              (props as { style?: object }).style,
              { opacity: 1 },
            ]}
          />
        ),
      })}
    >
      <Tab.Screen
        name="Chat"
        component={ChatStack}
        options={{
          tabBarLabel: t('tab.message'),
          tabBarIcon: ({ focused, color }) => (
            <TabIcon
              name="tab-message"
              size={22}
              color={color}
              focused={focused}
            />
          ),
          tabBarBadge:
            totalUnread > 0
              ? totalUnread > 99
                ? '99+'
                : totalUnread
              : undefined,
          tabBarBadgeStyle: styles.badge,
        }}
      />
      <Tab.Screen
        name="Friend"
        component={FriendStack}
        options={{
          tabBarLabel: t('tab.friend'),
          tabBarIcon: ({ focused, color }) => (
            <TabIcon
              name="tab-friend"
              size={22}
              color={color}
              focused={focused}
            />
          ),
          tabBarBadge:
            friendRequestCount > 0
              ? friendRequestCount > 99
                ? '99+'
                : friendRequestCount
              : undefined,
          tabBarBadgeStyle: styles.badge,
        }}
        listeners={({ navigation }) => ({
          // 无论当前是否已在好友 Tab，每次点击底部“好友”都强制回到 FriendList
          // 通过阻止默认行为，避免保留之前的子页面栈状态
          tabPress: e => {
            e.preventDefault();
            navigation.navigate('Friend', { screen: 'FriendList' });
          },
        })}
      />
      <Tab.Screen
        name="Group"
        component={GroupStack}
        options={{
          tabBarLabel: t('tab.group'),
          tabBarIcon: ({ focused, color }) => (
            <TabIcon
              name="tab-group"
              size={22}
              color={color}
              focused={focused}
            />
          ),
        }}
        listeners={({ navigation }) => ({
          // 每次点击底部“群聊”都回到群列表，避免从消息页创建群聊后切走再点群聊仍停在创建页
          tabPress: e => {
            e.preventDefault();
            navigation.navigate('Group', { screen: 'GroupList' });
          },
        })}
      />
      <Tab.Screen
        name="Mine"
        component={MineStack}
        options={{
          tabBarLabel: t('tab.mine'),
          tabBarIcon: ({ focused, color }) => (
            <TabIcon
              name="tab-mine"
              size={22}
              color={color}
              focused={focused}
            />
          ),
        }}
        listeners={({ navigation }) => ({
          tabPress: e => {
            const state = navigation.getState();
            const currentRoute = state.routes[state.index ?? 0];
            if (currentRoute?.name === 'Mine') {
              const mineState = (
                currentRoute as { state?: { routes?: { name: string }[] } }
              ).state;
              const routes = mineState?.routes ?? [];
              if (routes.length > 1) {
                // 已经在“我的”Tab 且栈中有子页面时，拦截默认行为并重置到 MineHome
                e.preventDefault();
                navigation.navigate('Mine', { screen: 'MineHome' });
              }
            }
          },
        })}
      />
    </Tab.Navigator>
  );
}

const styles = StyleSheet.create({
  tabBar: {
    backgroundColor: colors.card,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.border,
    height: TAB_BAR_BASE_HEIGHT,
    paddingBottom: TAB_BAR_MIN_BOTTOM_PADDING,
    paddingTop: 4,
    elevation: 0,
    shadowOpacity: 0,
  },
  tabLabel: {
    fontSize: 11,
    fontWeight: '500',
  },
  badge: {
    fontSize: 10,
    minWidth: 16,
    height: 16,
    lineHeight: 16,
    borderRadius: 8,
    paddingHorizontal: 3,
    backgroundColor: colors.danger,
  },
});
