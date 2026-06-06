import { Alert } from 'react-native';

export const APP_STORE_EXPERIENCE_MESSAGE =
  '此功能在完整版客户端中提供，请前往应用市场下载体验';

export function showAppStoreExperience(): void {
  Alert.alert('提示', APP_STORE_EXPERIENCE_MESSAGE, [{ text: '知道了' }]);
}
