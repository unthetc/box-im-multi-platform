
import { httpPost, httpDelete } from '../network/HttpClient';
import type { ApiResponse } from '../network/model/ApiResponse';

class EmptyBody {}

export function reportCidApi(cid: string): Promise<ApiResponse<object | null>> {
  const q = encodeURIComponent(cid.trim());
  return httpPost<object | null>(`user/reportCid?cid=${q}`, new EmptyBody());
}

export function removeCidApi(): Promise<ApiResponse<object | null>> {
  return httpDelete<object | null>('user/removeCid');
}
