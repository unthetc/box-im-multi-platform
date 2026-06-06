export const COMPLAINT_TYPE = [
  { val: 1, name: '对我造成骚扰' },
  { val: 2, name: '疑似诈骗' },
  { val: 3, name: '传播不良内容' },
  { val: 99, name: '其他不正规行为' },
] as const;

export interface ComplaintInitiateParams {
  targetType: number; // 1=用户 2=群聊


  targetId: number;
  targetName: string;
  type: number;
  content: string;
  images?: { originalUrl: string; thumbUrl: string }[];
}

export function initiateComplaint(data: ComplaintInitiateParams) {
  return api.post<unknown>('complaint/initiate', data);
}

export function getComplaintPage(status: number, maxPageId: number) {
  return api.get<ComplaintItem[]>(`complaint/page?maxPageId=${maxPageId}&status=${status}`);
}
