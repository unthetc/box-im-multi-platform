import { setAccessToken, setRefreshToken } from '../../../../core/network/HttpClient';
import { isApiSuccess } from '../../../../core/network/model/ApiResponse';
import { AppStateManager } from '../../../../core/common/state/AppStateManager';
import { GlobalStateManager } from '../../../../core/common/state/GlobalStateManager';
import { clearChatDraftStoreMemory } from '../../../../core/common/store/ChatDraftStore';
import { clearFavoriteStoreMemory } from '../../../../core/common/store/FavoriteLocalStore';
import { TokenManager, UserProfileSnapshot } from '../../../../core/common/manager/TokenManager';
import { WebSocketManager } from '../../../../core/network/websocket/WebSocketManager';
import { loginApi, registerApi, refreshTokenApi, getUserInfoApi } from '../api/AuthApi';
import { setUnauthorizedHandler } from '../../../../core/network/HttpClient';
import {
  registerPushWhenReady,
  removePushCidOnLogoutAsync,
  syncPushCidAfterLogin
} from '../../../../core/push/PushRegistrar';
import type { AuthRepository, AuthResult } from './AuthRepository';
import type { RegisterRequest } from '../model/RegisterRequest';
import type { UserInfoResponse, LoginResponse, RefreshTokenResponse } from '../model/LoginResponse';
import { log } from '../../../../core/common/util/Logger';

class AuthRepositoryImpl implements AuthRepository {
  async login(userName: string, password: string): Promise<AuthResult> {
    try {
      const res = await loginApi({ userName: userName, password: password, terminal: 1 });
      if (!isApiSuccess(res) || !res.data) {
        const fail: AuthResult = { success: false, message: res.message ?? '登录失败' };
        return fail;
      }
      const loginInfo: LoginResponse = res.data;
      setAccessToken(loginInfo.accessToken);
      setRefreshToken(loginInfo.refreshToken);
      TokenManager.saveTokens(loginInfo.accessToken, loginInfo.refreshToken, loginInfo.accessTokenExpiresIn);

      const userRes = await getUserInfoApi();
      if (isApiSuccess(userRes) && userRes.data) {
        const u = userRes.data as UserInfoResponse;
        TokenManager.saveUserProfile(
          new UserProfileSnapshot(
            u.id,
            u.userName,
            u.nickName,
            u.headImage ?? null,
            u.headImageThumb ?? null,
            u.sex ?? null,
            u.signature ?? null
          )
        );
      }

      WebSocketManager.connect(loginInfo.accessToken);
      syncPushCidAfterLogin();
      registerPushWhenReady();

      const ok: AuthResult = { success: true, data: loginInfo };
      return ok;
    } catch (e) {
      const msg = e instanceof Error ? e.message : '登录异常';
      const fail: AuthResult = { success: false, message: msg };
      return fail;
    }
  }

  async register(req: RegisterRequest): Promise<AuthResult> {
    try {
      const res = await registerApi(req);
      if (!isApiSuccess(res)) {
        const fail: AuthResult = { success: false, message: res.message ?? '注册失败' };
        return fail;
      }
      const ok: AuthResult = { success: true };
      return ok;
    } catch (e) {
      const msg = e instanceof Error ? e.message : '注册异常';
      const fail: AuthResult = { success: false, message: msg };
      return fail;
    }
  }

  logout(): void {
    WebSocketManager.disconnect();
    void (async (): Promise<void> => {
      await removePushCidOnLogoutAsync();
      clearChatDraftStoreMemory();
      clearFavoriteStoreMemory();
      TokenManager.clear();
      setAccessToken('');
      setRefreshToken('');
      AppStateManager.setInitialized(false);
      GlobalStateManager.setTotalUnreadCount(0);
      GlobalStateManager.setFriendRequestBadgeCount(0);
      
      AppStorage.setOrCreate('app_show_main', false);
    })();
  }

  async refreshToken(): Promise<boolean> {
    const rt = TokenManager.getRefreshToken();
    if (!rt) {
      log('Auth', 'refreshToken skipped: empty refreshToken');
      this.logout();
      return false;
    }
    try {
      const res = await refreshTokenApi(rt);
      if (!isApiSuccess(res) || !res.data) {
        log('Auth', `refreshToken failed code=${res.code} msg=${res.message ?? ''}`);
        this.logout();
        return false;
      }
      const d: RefreshTokenResponse = res.data;
      setAccessToken(d.accessToken);
      setRefreshToken(d.refreshToken);
      TokenManager.saveTokens(d.accessToken, d.refreshToken, d.accessTokenExpiresIn);
      
      WebSocketManager.connect(d.accessToken);
      return true;
    } catch (_e) {
      log('Auth', 'refreshToken exception -> logout');
      this.logout();
      return false;
    }
  }

  async getUserInfo(): Promise<UserInfoResponse | null> {
    try {
      const res = await getUserInfoApi();
      if (isApiSuccess(res) && res.data) return res.data;
      return null;
    } catch (_e) {
      return null;
    }
  }
}

export const authRepository: AuthRepository = new AuthRepositoryImpl();


setUnauthorizedHandler(() => authRepository.refreshToken());
