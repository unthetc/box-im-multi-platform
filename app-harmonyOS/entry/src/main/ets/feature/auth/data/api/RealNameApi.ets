
import { httpGet, httpPost } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';

export interface RealNameAuthInfoDto {
  authStatus: number;
  realName?: string | null;
  idCardNumber?: string | null;
  idCardFront?: string | null;
  idCardBack?: string | null;
  authTime?: string | null;
  auditTime?: string | null;
  failReason?: string | null;
}

export interface RealNameSubmitBody {
  realName: string;
  idCardNumber: string;
  idCardFront: string;
  idCardBack: string;
}

export async function getRealNameAuthInfoApi(): Promise<ApiResponse<RealNameAuthInfoDto>> {
  return httpGet<RealNameAuthInfoDto>('realname/auth/info');
}

export async function submitRealNameAuthApi(body: RealNameSubmitBody): Promise<ApiResponse<object>> {
  return httpPost<object>('realname/auth/submit', body);
}
