export interface ApiResponse<T = unknown> {
  code: number;
  message?: string;
  data: T | null;
}

export interface LoginRequest {
  userName: string;
  password: string;
  terminal?: number;
export interface LoginResponse {
  accessToken: string;
  refreshToken: string;
  accessTokenExpiresIn: number;
  refreshTokenExpiresIn: number;
}

export interface UserInfo {
  id: number;
  userName: string;
  nickName: string;
  headImage: string | null;
  headImageThumb?: string | null;
  sex?: number;
  signature?: string | null;
  phone?: string | null;
  email?: string | null;
  /** 是否在黑名单中 */ isInBlacklist?: boolean */}
