
import type { UserInfoResponse } from './LoginResponse';

export interface UserUpdatePayload {
  id: number;
  userName: string;
  nickName?: string | null;
  headImage?: string | null;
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
}

export function userInfoToUpdatePayload(u: UserInfoResponse): UserUpdatePayload {
  return {
    id: u.id,
    userName: u.userName,
    nickName: u.nickName,
    headImage: u.headImage,
    headImageThumb: u.headImageThumb ?? u.headImage,
    sex: u.sex ?? 0,
    signature: u.signature ?? null,
    phone: u.phone ?? null,
    email: u.email ?? null,
    companyName: u.companyName ?? null,
    type: u.type ?? 1,
    isBanned: u.isBanned ?? false,
    reason: u.reason ?? null,
    isManualApprove: u.isManualApprove ?? false,
    isAudioTip: u.isAudioTip ?? false,
    status: u.status ?? 0,
    authStatus: u.authStatus ?? 0,
    online: u.online ?? null
  };
}
