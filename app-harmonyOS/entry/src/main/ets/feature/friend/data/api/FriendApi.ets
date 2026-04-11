
import { httpGet, httpPost, httpPut, httpDelete } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';

export interface FriendResponse {
  id: number;
  nickName: string;
  headImage: string | null;
  remarkNickName: string | null;
  online?: boolean;
  isDnd?: boolean;
  isTop?: boolean;
  
  deleted?: boolean;
  companyName?: string | null;
}


export interface FriendRequestResponse {
  id: number;
  sendId?: number;
  sendNickName?: string | null;
  sendHeadImage?: string | null;
  recvId?: number;
  message?: string | null;
  status?: number;
  createTime?: number;
}


export interface SearchUserResponse {
  id: number;
  userName?: string | null;
  nickName?: string | null;
  headImage?: string | null;
  signature?: string | null;
  companyName?: string | null;
  
  isFriend?: boolean | number | string | null;
  
  isInBlacklist?: boolean;
}

export async function getFriendListApi(): Promise<ApiResponse<FriendResponse[]>> {
  return httpGet<FriendResponse[]>('friend/list');
}


export async function getFriendRequestListApi(): Promise<ApiResponse<FriendRequestResponse[]>> {
  return httpGet<FriendRequestResponse[]>('friend/request/list');
}


export async function searchUserApi(name: string): Promise<ApiResponse<SearchUserResponse[]>> {
  const encoded = encodeURIComponent(name);
  return httpGet<SearchUserResponse[]>('user/search?name=' + encoded);
}


export async function findUserApi(userId: number): Promise<ApiResponse<SearchUserResponse>> {
  return httpGet<SearchUserResponse>('user/find/' + userId);
}

interface IApplyFriendBody {
  friendId: number;
  remark: string;
}
interface IEmptyBody {
}
interface IUpdateRemarkBody {
  friendId: number;
  remarkNickName: string;
}
interface IFriendTopBody {
  friendId: number;
  isTop: boolean;
}
interface IFriendDndBody {
  friendId: number;
  isDnd: boolean;
}


export async function applyFriendApi(friendId: number, remark: string | null): Promise<ApiResponse<FriendRequestResponse>> {
  const body: IApplyFriendBody = { friendId: friendId, remark: remark ?? '' };
  return httpPost<FriendRequestResponse>('friend/request/apply', body);
}


export async function approveFriendRequestApi(requestId: number): Promise<ApiResponse<object>> {
  const body: IEmptyBody = {};
  return httpPost<object>('friend/request/approve?id=' + requestId, body);
}


export async function rejectFriendRequestApi(requestId: number): Promise<ApiResponse<object>> {
  const body: IEmptyBody = {};
  return httpPost<object>('friend/request/reject?id=' + requestId, body);
}


export async function recallFriendRequestApi(requestId: number): Promise<ApiResponse<object>> {
  const body: IEmptyBody = {};
  return httpPost<object>('friend/request/recall?id=' + requestId, body);
}


export async function updateFriendRemarkApi(friendId: number, remarkNickName: string | null): Promise<ApiResponse<object>> {
  const body: IUpdateRemarkBody = { friendId: friendId, remarkNickName: remarkNickName ?? '' };
  return httpPut<object>('friend/update/remark', body);
}


export async function deleteFriendApi(friendId: number): Promise<ApiResponse<object>> {
  return httpDelete<object>('friend/delete/' + friendId);
}


export async function setFriendTopApi(friendId: number, isTop: boolean): Promise<ApiResponse<object>> {
  const body: IFriendTopBody = { friendId: friendId, isTop: isTop };
  return httpPut<object>('friend/top', body);
}


export async function setFriendDndApi(friendId: number, isDnd: boolean): Promise<ApiResponse<object>> {
  const body: IFriendDndBody = { friendId: friendId, isDnd: isDnd };
  return httpPut<object>('friend/dnd', body);
}
