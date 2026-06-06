const ENV = typeof __DEV__ !== 'undefined' && !__DEV__ ? 'PROD' : 'DEV';

const SCAN_BASE = 'https://www.boxim.online/h5';
const PROTOCOL_URL = 'https://www.boxim.online/user-agreement.html';
const PRIVACY_URL = 'https://www.boxim.online/privacy-policy.html';

export const config = {
  BASE_URL:
    ENV === 'PROD'
      ? 'https://www.boxim.online/api'
      : 'https://www.boxim.online/api',
  WS_URL:
    ENV === 'PROD' ? 'wss://www.boxim.online/im' : 'wss://www.boxim.online/im',
  /** 扫码 H5 基础地址
  SCAN_URL: SCAN_BASE,
  PROTOCOL_URL,
  PRIVACY_URL,
} as const;
