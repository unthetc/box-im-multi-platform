const Stack = createNativeStackNavigator<ChatStackParamList>();

export function ChatStack() {
  return (
    <Stack.Navigator screenOptions={{ headerShown: false }}>
      <Stack.Screen name="ChatList" component={ChatListScreen} />
      <Stack.Screen name="ChatBox" component={ChatBoxScreen} />
      <Stack.Screen name="ChatHistory" component={ChatHistoryScreen} />
      <Stack.Screen name="ChatHistoryFile" component={ChatHistoryFileScreen} />
      <Stack.Screen name="ChatHistoryImage" component={ChatHistoryImageScreen} />
      <Stack.Screen name="SystemNotificationList" component={SystemNotificationListScreen} />
      <Stack.Screen name="SystemNotificationContent" component={SystemNotificationContentScreen} />
      <Stack.Screen name="Scan" component={ScanScreen} />
      <Stack.Screen name="QrLoginConfirm" component={QrLoginConfirmScreen} />
      <Stack.Screen name="ContactSelector" component={ContactSelectorScreen} />
      <Stack.Screen name="ChatMergeForwardDetail" component={ChatMergeForwardDetailScreen} />
      <Stack.Screen name="FavoriteCenter" component={FavoriteCenterScreen} />
      <Stack.Screen name="FavoriteDetail" component={FavoriteDetailScreen} />
    </Stack.Navigator>
  );
}
