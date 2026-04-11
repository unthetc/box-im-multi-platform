
export interface LoginResponse {
  accessToken: string;
  refreshToken: string;
  accessTokenExpiresIn: number;
  refreshTokenExpiresIn: number;
}

export interface RefreshTokenResponse {
  accessToken: string;
  refreshToken: string;
  accessTokenExpiresIn: number;
  refreshTokenExpiresIn: number;
}


export interface UserInfoResponse {
  id: number;
  userName: string;
  nickName: string;
  headImage: string | null;
  headImageThumb?: string | null;
  sex?: number | null;
  signature?: string | null;
  phone?: string | null;
  email?: string | null;
  companyName?: string | null;
  type?: number | null;
  isBanned?: boolean | null;
  reason?: string | null;
  isManualApprove?: boolean | null;
  isAudioTip?: boolean | null;
  status?: number | null;
  authStatus?: number | null;
  online?: boolean | null;
  createdTime?: number | null;
  deleted?: boolean;
}
