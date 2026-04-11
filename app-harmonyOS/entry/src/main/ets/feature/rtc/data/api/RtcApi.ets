
import { httpGet, httpPost } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';


export class EmptyRtcPostBody {}

const RTC_EMPTY_POST: EmptyRtcPostBody = new EmptyRtcPostBody();

export interface SdpInfo {
  type: string;
  sdp: string;
}

export interface IceCandidateInfo {
  sdpMid: string | null;
  sdpMLineIndex: number;
  candidate: string;
}

export interface GroupSetupUserInfoBody {
  id: number;
  nickName: string;
  headImage: string;
  isCamera?: boolean;
  isMicroPhone?: boolean;
  isShareScreen?: boolean;
}

export interface GroupSetupRequestBody {
  groupId: number;
  userInfos: GroupSetupUserInfoBody[];
}

export interface GroupInviteRequestBody {
  groupId: number;
  userInfos: GroupSetupUserInfoBody[];
}

export interface GroupDeviceRequestBody {
  groupId: number;
  isCamera: boolean;
  isMicroPhone: boolean;
  isShareScreen?: boolean;
}


export interface GroupSdpRequestBody {
  groupId: number;
  userId: number;
  offer?: string | null;
  answer?: string | null;
}

export interface GroupCandidateRequestBody {
  groupId: number;
  userId: number;
  candidate: string;
}

export interface GroupCallUserInfoDto {
  id: number;
  nickName: string;
  headImage?: string | null;
}

export interface GroupCallInfoDto {
  isChating?: boolean;
  host?: GroupCallUserInfoDto | null;
  userInfos?: GroupCallUserInfoDto[] | null;
}


export async function rtcPrivateSetupApi(uid: number, mode: string): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/setup?uid=' + uid + '&mode=' + encodeURIComponent(mode), RTC_EMPTY_POST);
}

export async function rtcPrivateAcceptApi(uid: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/accept?uid=' + uid, RTC_EMPTY_POST);
}

export async function rtcPrivateRejectApi(uid: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/reject?uid=' + uid, RTC_EMPTY_POST);
}

export async function rtcPrivateCancelApi(uid: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/cancel?uid=' + uid, RTC_EMPTY_POST);
}

export async function rtcPrivateHandupApi(uid: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/handup?uid=' + uid, RTC_EMPTY_POST);
}

export async function rtcPrivateFailedApi(uid: number, reason: string): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/failed?uid=' + uid + '&reason=' + encodeURIComponent(reason), RTC_EMPTY_POST);
}

export async function rtcPrivateHeartbeatApi(uid: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/heartbeat?uid=' + uid, RTC_EMPTY_POST);
}

export async function sendPrivateOfferApi(uid: number, offer: SdpInfo): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/offer?uid=' + uid, offer);
}

export async function sendPrivateAnswerApi(uid: number, answer: SdpInfo): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/answer?uid=' + uid, answer);
}

export async function sendPrivateCandidateApi(uid: number, candidate: IceCandidateInfo): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/private/candidate?uid=' + uid, candidate);
}

export async function getGroupCallInfoApi(groupId: number): Promise<ApiResponse<GroupCallInfoDto>> {
  return httpGet<GroupCallInfoDto>('webrtc/group/info?groupId=' + groupId);
}

export async function rtcGroupSetupApi(body: GroupSetupRequestBody): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/setup', body);
}

export async function rtcGroupAcceptApi(groupId: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/accept?groupId=' + groupId, RTC_EMPTY_POST);
}

export async function rtcGroupRejectApi(groupId: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/reject?groupId=' + groupId, RTC_EMPTY_POST);
}

export async function rtcGroupJoinApi(groupId: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/join?groupId=' + groupId, RTC_EMPTY_POST);
}

export async function rtcGroupQuitApi(groupId: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/quit?groupId=' + groupId, RTC_EMPTY_POST);
}

export async function rtcGroupCancelApi(groupId: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/cancel?groupId=' + groupId, RTC_EMPTY_POST);
}

export async function rtcGroupInviteApi(body: GroupInviteRequestBody): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/invite', body);
}

export async function rtcGroupOfferApi(body: GroupSdpRequestBody): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/offer', body);
}

export async function rtcGroupAnswerApi(body: GroupSdpRequestBody): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/answer', body);
}

export async function rtcGroupCandidateApi(body: GroupCandidateRequestBody): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/candidate', body);
}

export async function rtcGroupDeviceApi(body: GroupDeviceRequestBody): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/device', body);
}

export async function rtcGroupHeartbeatApi(groupId: number): Promise<ApiResponse<object>> {
  return httpPost<object>('webrtc/group/heartbeat?groupId=' + groupId, RTC_EMPTY_POST);
}
