import { httpDelete, httpGet, httpPost, httpPut, httpPutWithHeaders } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';
import type { LoginRequest } from '../model/LoginRequest';
import type { LoginResponse, RefreshTokenResponse, UserInfoResponse } from '../model/LoginResponse';
import type { RegisterRequest } from '../model/RegisterRequest';
import type { UserUpdatePayload } from '../model/UserUpdatePayload';

interface ILoginBody {
  userName: string;
  password: string;
  terminal: number;
}

export async function loginApi(req: LoginRequest): Promise<ApiResponse<LoginResponse>> {
  const body: ILoginBody = { userName: req.userName, password: req.password, terminal: req.terminal ?? 1 };
  return httpPost<LoginResponse>('login', body);
}

export async function registerApi(req: RegisterRequest): Promise<ApiResponse<object>> {
  return httpPost<object>('register', req);
}

interface IRefreshTokenHeaders {
  refreshToken: string;
}

export async function refreshTokenApi(refreshToken: string): Promise<ApiResponse<RefreshTokenResponse>> {
  
  const headers: IRefreshTokenHeaders = { refreshToken: refreshToken };
  return httpPutWithHeaders<RefreshTokenResponse>('refreshToken', headers);
}

export async function getUserInfoApi(): Promise<ApiResponse<UserInfoResponse>> {
  return httpGet<UserInfoResponse>('user/self');
}


export async function updateUserApi(body: UserUpdatePayload): Promise<ApiResponse<Record<string, object | null> | null>> {
  return httpPut<Record<string, object | null> | null>('user/update', body);
}

interface IModifyPwdBody {
  oldPassword: string;
  newPassword: string;
  confirmPassword: string;
}

export async function modifyPwdApi(oldPassword: string, newPassword: string, confirmPassword: string): Promise<ApiResponse<object>> {
  const body: IModifyPwdBody = { oldPassword: oldPassword, newPassword: newPassword, confirmPassword: confirmPassword };
  return httpPut<object>('modifyPwd', body);
}

interface IBindPhoneBody {
  phone: string;
  code: string;
}

export async function bindPhoneApi(phone: string, code: string): Promise<ApiResponse<object>> {
  const body: IBindPhoneBody = { phone: phone, code: code };
  return httpPut<object>('user/bindPhone', body);
}

interface IBindEmailBody {
  email: string;
  code: string;
}

export async function bindEmailApi(email: string, code: string): Promise<ApiResponse<object>> {
  const body: IBindEmailBody = { email: email, code: code };
  return httpPut<object>('user/bindEmail', body);
}


export interface ResetPwdRequest {
  mode: string;
  phone?: string;
  email?: string;
  code?: string;
  password: string;
  confirmPassword: string;
}

export async function resetPwdApi(req: ResetPwdRequest): Promise<ApiResponse<object>> {
  return httpPut<object>('resetPwd', req as object);
}


export async function setManualApproveApi(enabled: boolean): Promise<ApiResponse<object>> {
  const q = enabled ? 'true' : 'false';
  return httpPut<object>(`user/manualApprove?enabled=${q}`);
}


export async function setAudioTipApi(enabled: boolean): Promise<ApiResponse<object>> {
  const q = enabled ? 'true' : 'false';
  return httpPut<object>(`user/audioTip?enabled=${q}`);
}


export async function unregisterApi(): Promise<ApiResponse<object>> {
  return httpDelete<object>('unregister');
}
