const Stack = createNativeStackNavigator<GroupStackParamList>();

export function GroupStack() {
  return (
    <Stack.Navigator screenOptions={{ headerShown: false }}>
      <Stack.Screen name="GroupList" component={GroupListScreen} />
      <Stack.Screen name="GroupDetail" component={GroupDetailScreen} />
      <Stack.Screen name="GroupInvite" component={GroupInviteScreen} />
      <Stack.Screen name="GroupMemberList" component={GroupMemberListScreen} />
      <Stack.Screen name="GroupManager" component={GroupManagerScreen} />
      <Stack.Screen name="GroupQrCode" component={GroupQrCodeScreen} />
      <Stack.Screen name="CreateGroup" component={CreateGroupScreen} />
      <Stack.Screen name="GroupEdit" component={GroupEditScreen} />
    </Stack.Navigator>
  );
}
