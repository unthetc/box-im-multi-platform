const PREFIX = '@boxim/';

export async function getItem<T>(key: string): Promise<T | null> {
  try {
    const raw = await AsyncStorage.getItem(PREFIX + key);
    return raw == null ? null : (JSON.parse(raw) as T);
  } catch {
    return null;
  }
}

export async function setItem(key: string, value: unknown): Promise<void> {
  await AsyncStorage.setItem(PREFIX + key, JSON.stringify(value));
}

export async function removeItem(key: string): Promise<void> {
  await AsyncStorage.removeItem(PREFIX + key);
}

export const STORAGE_KEYS = {
  LOGIN_INFO: 'loginInfo',
  USER_INFO: 'userInfo',
  CREDENTIALS: 'credentials',
  /** 是否已 */ PRIVACY_CONSENT_ACCEPTED: 'privacyConsentAccepted' */} as const;
