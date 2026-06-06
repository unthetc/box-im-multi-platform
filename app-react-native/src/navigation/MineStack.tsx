const Stack = createNativeStackNavigator<MineStackParamList>();

export function MineStack() {
  return (
    <Stack.Navigator screenOptions={{ headerShown: false }}>
      <Stack.Screen name="MineHome" component={MineScreen} />
      <Stack.Screen name="PersonalProfile" component={PersonalProfileScreen} />
      <Stack.Screen name="MyQrCode" component={MyQrCodeScreen} />
      <Stack.Screen name="Settings" component={SettingsScreen} />
      <Stack.Screen name="AccountSecurity" component={AccountSecurityScreen} />
      <Stack.Screen name="ComplaintHistory" component={ComplaintHistoryScreen} />
      <Stack.Screen name="ComplaintInitiate" component={ComplaintInitiateScreen} />
      <Stack.Screen name="ChangePassword" component={ChangePasswordScreen} />
      <Stack.Screen name="About" component={AboutScreen} />
      <Stack.Screen name="BindPhone" component={BindPhoneScreen} />
      <Stack.Screen name="BindEmail" component={BindEmailScreen} />
      <Stack.Screen name="RealName" component={RealNameScreen} />
      <Stack.Screen name="TeenagerMode" component={TeenagerModeScreen} />
      <Stack.Screen name="PrivacySettings" component={PrivacySettingsScreen} />
      <Stack.Screen name="Unregister" component={UnregisterScreen} />
    </Stack.Navigator>
  );
}
