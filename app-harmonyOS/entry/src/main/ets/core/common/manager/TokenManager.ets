
import { setAccessToken, setRefreshToken } from '../../network/HttpClient';
import common from '@ohos.app.ability.common';
import { log } from '../util/Logger';
const KEY_ACCESS_TOKEN = 'accessToken';
const KEY_REFRESH_TOKEN = 'refreshToken';
const KEY_USER_ID = 'userId';
const KEY_USER_NAME = 'userName';
const KEY_NICK_NAME = 'nickName';
const KEY_HEAD_IMAGE = 'headImage';
const KEY_HEAD_IMAGE_THUMB = 'headImageThumb';
const KEY_SEX = 'sex';
const KEY_SIGNATURE = 'signature';
const PREF_NAME = 'boxim_token';

export interface IPreferencesStore {
  get(key: string, def: string): Promise<string>;
  put(key: string, value: string): Promise<void>;
  flush(): Promise<void>;
}

export interface IPreferencesModule {
  getPreferences(ctx: common.Context, name: string): Promise<IPreferencesStore>;
}


export interface IUserProfileSnapshot {
  id: number;
  userName: string;
  nickName: string;
  headImage: string | null;
  headImageThumb?: string | null;
  sex?: number | null;
  signature?: string | null;
}

export class UserProfileSnapshot implements IUserProfileSnapshot {
  id: number;
  userName: string;
  nickName: string;
  headImage: string | null;
  headImageThumb?: string | null;
  sex?: number | null;
  signature?: string | null;
  constructor(
    id: number,
    userName: string,
    nickName: string,
    headImage: string | null,
    headImageThumb?: string | null,
    sex?: number | null,
    signature?: string | null
  ) {
    this.id = id;
    this.userName = userName;
    this.nickName = nickName;
    this.headImage = headImage;
    this.headImageThumb = headImageThumb;
    this.sex = sex;
    this.signature = signature;
  }
}

class TokenManagerImpl {
  private accessToken: string = '';
  private refreshToken: string = '';
  private userId: number = 0;
  private userName: string = '';
  private nickName: string = '';
  private headImage: string = '';
  private headImageThumb: string = '';
  private sex: number = 0;
  private signature: string = '';
  private prefContext: common.Context | null = null;
  private prefsModule: IPreferencesModule | null = null;

  setContext(context: common.Context): void {
    this.prefContext = context;
  }

  setPreferences(module: IPreferencesModule): void {
    this.prefsModule = module;
  }

  
  async loadFromPreferences(): Promise<void> {
    if (this.prefContext == null || this.prefsModule == null) return;
    try {
      const store: IPreferencesStore = await this.prefsModule.getPreferences(this.prefContext, PREF_NAME);
      this.accessToken = await store.get(KEY_ACCESS_TOKEN, '') ?? '';
      this.refreshToken = await store.get(KEY_REFRESH_TOKEN, '') ?? '';
      const uid = await store.get(KEY_USER_ID, '0') ?? '0';
      this.userId = parseInt(uid, 10) || 0;
      this.userName = await store.get(KEY_USER_NAME, '') ?? '';
      this.nickName = await store.get(KEY_NICK_NAME, '') ?? '';
      this.headImage = await store.get(KEY_HEAD_IMAGE, '') ?? '';
      this.headImageThumb = await store.get(KEY_HEAD_IMAGE_THUMB, '') ?? '';
      const sx = await store.get(KEY_SEX, '0') ?? '0';
      this.sex = parseInt(sx, 10) || 0;
      this.signature = await store.get(KEY_SIGNATURE, '') ?? '';
      setAccessToken(this.accessToken);
      setRefreshToken(this.refreshToken);
      log('Auth', `TokenManager.loadFromPreferences ok loggedIn=${this.accessToken.length > 0} uid=${this.userId}`);
    } catch (_) {
    }
  }

  private async saveToPreferences(): Promise<void> {
    if (this.prefContext == null || this.prefsModule == null) return;
    try {
      const store: IPreferencesStore = await this.prefsModule.getPreferences(this.prefContext, PREF_NAME);
      await store.put(KEY_ACCESS_TOKEN, this.accessToken);
      await store.put(KEY_REFRESH_TOKEN, this.refreshToken);
      await store.put(KEY_USER_ID, String(this.userId));
      await store.put(KEY_USER_NAME, this.userName);
      await store.put(KEY_NICK_NAME, this.nickName);
      await store.put(KEY_HEAD_IMAGE, this.headImage);
      await store.put(KEY_HEAD_IMAGE_THUMB, this.headImageThumb);
      await store.put(KEY_SEX, String(this.sex));
      await store.put(KEY_SIGNATURE, this.signature);
      await store.flush();
    } catch (_) {
    }
  }

  saveTokens(accessToken: string, refreshToken: string, _accessTokenExpiresIn: number): void {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    
    setAccessToken(this.accessToken);
    setRefreshToken(this.refreshToken);
    log('Auth', `TokenManager.saveTokens tokenLen=${accessToken.length}`);
    this.saveToPreferences();
  }

  saveUserInfo(userId: number, userName: string, nickName: string, headImage: string): void {
    this.userId = userId;
    this.userName = userName;
    this.nickName = nickName;
    this.headImage = headImage;
    if (this.headImageThumb.length === 0) {
      this.headImageThumb = headImage;
    }
    log('Auth', `TokenManager.saveUserInfo uid=${userId} userName=${userName}`);
    this.saveToPreferences();
  }

  
  saveUserProfile(u: IUserProfileSnapshot): void {
    this.userId = u.id;
    this.userName = u.userName;
    this.nickName = u.nickName;
    this.headImage = u.headImage ?? '';
    this.headImageThumb = u.headImageThumb ?? u.headImage ?? '';
    this.sex = u.sex ?? 0;
    this.signature = u.signature ?? '';
    log('Auth', `TokenManager.saveUserProfile uid=${u.id} userName=${u.userName}`);
    this.saveToPreferences();
  }

  getAccessToken(): string {
    return this.accessToken;
  }

  getRefreshToken(): string {
    return this.refreshToken;
  }

  getUserId(): number {
    return this.userId;
  }

  getUserName(): string {
    return this.userName;
  }

  getNickName(): string {
    return this.nickName;
  }

  getHeadImage(): string {
    return this.headImage;
  }

  getHeadImageThumb(): string {
    return this.headImageThumb.length > 0 ? this.headImageThumb : this.headImage;
  }

  getSex(): number {
    return this.sex;
  }

  getSignature(): string {
    return this.signature;
  }

  clear(): void {
    this.accessToken = '';
    this.refreshToken = '';
    this.userId = 0;
    this.userName = '';
    this.nickName = '';
    this.headImage = '';
    this.headImageThumb = '';
    this.sex = 0;
    this.signature = '';
    
    setAccessToken('');
    setRefreshToken('');
    log('Auth', 'TokenManager.clear');
    this.saveToPreferences();
  }

  isLoggedIn(): boolean {
    return this.accessToken.length > 0;
  }
}

export const TokenManager = new TokenManagerImpl();
