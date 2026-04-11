import {
  getFriendListApi,
  getFriendRequestListApi,
  approveFriendRequestApi,
  rejectFriendRequestApi,
  recallFriendRequestApi,
  type FriendRequestResponse
} from '../api/FriendApi';
import { isApiSuccess } from '../../../../core/network/model/ApiResponse';
import type { Friend } from '../../../../core/domain/model/Friend';
import type { FriendRequest } from '../../../../core/domain/model/Friend';
import type { FriendListResult, FriendRepository } from '../../../../core/domain/repository/FriendRepository';

export interface IFriendApiItem {
  id: number;
  nickName: string;
  headImage: string | null;
  remarkNickName?: string | null;
  online?: boolean;
  isDnd?: boolean;
  isTop?: boolean;
  deleted?: boolean;
  companyName?: string | null;
}

function mapFriendResponse(r: IFriendApiItem): Friend {
  return {
    id: r.id,
    nickName: r.nickName,
    headImage: r.headImage,
    remarkNickName: r.remarkNickName ?? null,
    online: r.online ?? false,
    isDnd: r.isDnd ?? false,
    isTop: r.isTop ?? false,
    deleted: r.deleted ?? false,
    companyName: r.companyName ?? null
  };
}

function mapFriendRequestResponse(r: FriendRequestResponse): FriendRequest {
  return {
    id: r.id,
    senderId: r.sendId ?? 0,
    senderNickName: r.sendNickName ?? '',
    senderHeadImage: r.sendHeadImage ?? null,
    receiverId: r.recvId ?? 0,
    message: r.message ?? null,
    status: r.status ?? 0,
    requestTime: r.createTime ?? 0
  };
}

class FriendRepositoryImpl implements FriendRepository {
  async getFriendListResult(): Promise<FriendListResult> {
    try {
      const res = await getFriendListApi();
      if (isApiSuccess(res) && res.data && Array.isArray(res.data)) {
        const out: FriendListResult = { list: res.data.map(mapFriendResponse), errorMessage: null, code: res.code };
        return out;
      }
      const failed: FriendListResult = { list: [], errorMessage: res.message ?? '', code: res.code };
      return failed;
    } catch (e) {
      const msg = (e instanceof Error) ? e.message : '';
      const err: FriendListResult = { list: [], errorMessage: msg, code: 0 };
      return err;
    }
  }

  async getFriendList(): Promise<Friend[]> {
    const r = await this.getFriendListResult();
    return r.list;
  }

  async getRequestList(): Promise<FriendRequest[]> {
    try {
      const res = await getFriendRequestListApi();
      if (isApiSuccess(res) && res.data && Array.isArray(res.data)) {
        return res.data.map(mapFriendRequestResponse);
      }
      return [];
    } catch {
      return [];
    }
  }

  async approveRequest(requestId: number): Promise<boolean> {
    const res = await approveFriendRequestApi(requestId);
    return isApiSuccess(res);
  }

  async rejectRequest(requestId: number): Promise<boolean> {
    const res = await rejectFriendRequestApi(requestId);
    return isApiSuccess(res);
  }

  async recallRequest(requestId: number): Promise<boolean> {
    const res = await recallFriendRequestApi(requestId);
    return isApiSuccess(res);
  }
}

export const friendRepository: FriendRepository = new FriendRepositoryImpl();
