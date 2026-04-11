
export interface AppConfigType {
  SCAN_URL: string;
  PROTOCOL_URL: string;
  PRIVACY_URL: string;
  BASE_URL: string;
  WS_URL: string;
  
  RTC_ICE_SERVERS: object[];
}

export const AppConfig: AppConfigType = {
  SCAN_URL: 'https://boxim.top/scan',
  PROTOCOL_URL: 'https://www.novemchat.com/user-agreement.html',
  PRIVACY_URL: 'https://www.novemchat.com/privacy-policy.html',
  BASE_URL: 'https://www.boxim.online/api',
  WS_URL: 'wss://www.boxim.online/im',
  RTC_ICE_SERVERS: []
};
