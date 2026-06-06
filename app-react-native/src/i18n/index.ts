import i18n from 'i18next';
import type { InitOptions } from 'i18next';
import { initReactI18next } from 'react-i18next';

import zh from './locales/zh.json';
import en from './locales/en.json';

const initOptions = {
  resources: {
    zh: { translation: zh },
    en: { translation: en },
  },
  lng: 'zh',
  fallbackLng: 'zh',
  interpolation: {
    escapeValue: false,
  },
  compatibilityJSON: 'v3',
  useSuspense: false,
} as unknown as InitOptions;

// 不使用系统语言检测，默认使用中文，可在个人中心手动切换为英文
if (!i18n.isInitialized) {
  void i18n.use(initReactI18next).init(initOptions);
}

export default i18n;
