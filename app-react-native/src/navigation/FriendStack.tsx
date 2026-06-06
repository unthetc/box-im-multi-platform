const Stack = createNativeStackNavigator<FriendStackParamList>();

export function FriendStack() {
  return (
    <Stack.Navigator screenOptions={{ headerShown: false }}>
      <Stack.Screen name="FriendList" component={FriendListScreen} />
      <Stack.Screen name="FriendRequestList" component={FriendRequestListScreen} />
      <Stack.Screen name="UserSearch" component={UserSearchScreen} />
      <Stack.Screen name="FriendApply" component={FriendApplyScreen} />
      <Stack.Screen name="FriendDetail" component={FriendDetailScreen} />
    </Stack.Navigator>
  );
}
