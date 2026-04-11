
import { httpGet } from '../../../../core/network/HttpClient';
import { httpPost } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';

export interface ComplaintPageItem {
  id: number;
  targetType: number;
  targetId: number;
  targetName: string;
  type: number;
  content: string;
  status: number;
  createTime: string;
  resolvedTime?: string | null;
  resolvedType?: number | null;
  resolvedSummary?: string | null;
  images?: ComplaintImageDto[] | null;
}

export async function getComplaintPageApi(maxPageId: number, status: number): Promise<ApiResponse<ComplaintPageItem[]>> {
  return httpGet<ComplaintPageItem[]>(`complaint/page?maxPageId=${maxPageId}&status=${status}`);
}

export interface ComplaintImageDto {
  originUrl: string;
  thumbUrl: string;
}

export interface ComplaintInitiateRequest {
  type: number;
  content: string;
  images?: ComplaintImageDto[] | null;
  targetType: number;
  targetId: string;
  targetName: string;
}

export async function initiateComplaintApi(req: ComplaintInitiateRequest): Promise<ApiResponse<object>> {
  return httpPost<object>('complaint/initiate', req);
}

export async function getComplaintInfoApi(id: number): Promise<ApiResponse<ComplaintPageItem>> {
  return httpGet<ComplaintPageItem>(`complaint/info?id=${id}`);
}
