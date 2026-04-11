
import { httpPost, httpDelete } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';

interface IEmptyBody {
}

export async function addToBlacklistApi(userId: number): Promise<ApiResponse<object>> {
  const body: IEmptyBody = {};
  return httpPost<object>(`blacklist/add?userId=${userId}`, body);
}

export async function removeFromBlacklistApi(userId: number): Promise<ApiResponse<object>> {
  return httpDelete<object>(`blacklist/remove?userId=${userId}`);
}

