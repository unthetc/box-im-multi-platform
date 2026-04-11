
import { MessageType } from '../../../core/common/constants/MessageConstants';
import { GlobalStateManager, type RtcMessagePayload, type IncomingGroupCallSnapshot } from '../../../core/common/state/GlobalStateManager';
import { TokenManager } from '../../../core/common/manager/TokenManager';
import {
  rtcPrivateSetupApi,
  rtcPrivateAcceptApi,
  rtcPrivateRejectApi,
  rtcPrivateCancelApi,
  rtcPrivateHandupApi,
  rtcPrivateFailedApi,
  rtcPrivateHeartbeatApi,
  rtcGroupSetupApi,
  rtcGroupAcceptApi,
  rtcGroupRejectApi,
  rtcGroupQuitApi,
  rtcGroupCancelApi,
  rtcGroupJoinApi,
  rtcGroupOfferApi,
  rtcGroupAnswerApi,
  rtcGroupCandidateApi,
  rtcGroupDeviceApi,
  rtcGroupHeartbeatApi,
  sendPrivateOfferApi,
  sendPrivateAnswerApi,
  sendPrivateCandidateApi,
  type SdpInfo,
  type IceCandidateInfo,
  type GroupSetupUserInfoBody,
  type GroupSetupRequestBody,
  type GroupSdpRequestBody,
  type GroupDeviceRequestBody
} from '../data/api/RtcApi';
import { getWebRtcClient } from './WebRtcClient';
import { getIsForeground } from '../../../core/common/state/AppLifecycleStore';
import { publishIncomingCallNotification, cancelIncomingCallNotification } from '../system/RtcIncomingNotification';
import { applyPreferredAudioRoute } from '../system/AudioRouteManager';
import { getAppContext } from '../../../core/common/AppContextHolder';
import type common from '@ohos.app.ability.common';
import { isApiSuccess } from '../../../core/network/model/ApiResponse';
import { log } from '../../../core/common/util/Logger';

export type CallMode = 'voice' | 'video';
export type CallState = 'idle' | 'calling' | 'ringing' | 'connecting' | 'connected' | 'ended';

export interface GroupCallMember {
  id: number;
  nickName: string;
  headImage: string;
  isMuted: boolean;
  isCameraOn: boolean;
}

export interface CallInfo {
  callId: string;
  isGroup: boolean;
  targetId: number;
  targetName: string;
  targetAvatar: string | null;
  mode: CallMode;
  state: CallState;
  isIncoming: boolean;
  isHost?: boolean;
  startTime: number;
  tip?: string | null;
  members?: GroupCallMember[];
  isMicEnabled?: boolean;
  isCameraEnabled?: boolean;
  isFrontCamera?: boolean;
  localHasAudio?: boolean;
  localHasVideo?: boolean;
  remoteHasAudio?: boolean;
  remoteHasVideo?: boolean;
}

type CallStateListener = (info: CallInfo | null) => void;

interface IParsedSdp {
  type?: string;
  sdp?: string;
}

interface IParsedCandidate {
  sdpMid?: string | null;
  sdpMLineIndex?: number;
  candidate?: string;
}

interface IStartPrivateParams {
  targetId: number;
  targetName: string;
  targetAvatar: string | null;
  mode: CallMode;
}


export interface IStartCallLegacyParams {
  targetId: number;
  targetName: string;
  targetAvatar: string | null;
  isGroup: boolean;
  mode: CallMode;
}


interface ICallInfoPatch {
  state?: CallState;
  isHost?: boolean;
  tip?: string | null;
  members?: GroupCallMember[];
  isMicEnabled?: boolean;
  isCameraEnabled?: boolean;
  isFrontCamera?: boolean;
  localHasAudio?: boolean;
  localHasVideo?: boolean;
  remoteHasAudio?: boolean;
  remoteHasVideo?: boolean;
  startTime?: number;
}

export function createPrivateCallLegacyParams(
  targetId: number,
  targetName: string,
  targetAvatar: string | null,
  mode: CallMode
): IStartCallLegacyParams {
  const p: IStartCallLegacyParams = {
    targetId: targetId,
    targetName: targetName,
    targetAvatar: targetAvatar,
    isGroup: false,
    mode: mode
  };
  return p;
}

function mapSetupUserToGroupMember(u: GroupSetupUserInfoBody): GroupCallMember {
  const m: GroupCallMember = {
    id: u.id,
    nickName: u.nickName,
    headImage: u.headImage ?? '',
    isMuted: !(u.isMicroPhone !== false),
    isCameraOn: u.isCamera === true
  };
  return m;
}

const CALLING_TIMEOUT_MS = 60000;
const CONNECTING_TIMEOUT_MS = 30000;
const MAX_GROUP_MEMBERS = 9;

function parseSdp(content: string | undefined): SdpInfo | null {
  if (!content || content.length === 0) {
    return null;
  }
  try {
    const o: IParsedSdp = JSON.parse(content) as IParsedSdp;
    if (o && typeof o.type === 'string' && typeof o.sdp === 'string') {
      const sdp: SdpInfo = { type: o.type, sdp: o.sdp };
      return sdp;
    }
  } catch (_) {
  }
  return null;
}

function parseCandidate(content: string | undefined): IceCandidateInfo | null {
  if (!content || content.length === 0) {
    return null;
  }
  try {
    const o: IParsedCandidate = JSON.parse(content) as IParsedCandidate;
    if (o && typeof o.candidate === 'string') {
      const ice: IceCandidateInfo = {
        sdpMid: o.sdpMid ?? null,
        sdpMLineIndex: typeof o.sdpMLineIndex === 'number' ? o.sdpMLineIndex : 0,
        candidate: o.candidate
      };
      return ice;
    }
  } catch (_) {
  }
  return null;
}

function copyCall(c: CallInfo, patch: ICallInfoPatch): CallInfo {
  const out: CallInfo = {
    callId: c.callId,
    isGroup: c.isGroup,
    targetId: c.targetId,
    targetName: c.targetName,
    targetAvatar: c.targetAvatar,
    mode: c.mode,
    state: patch.state ?? c.state,
    isIncoming: c.isIncoming,
    isHost: patch.isHost ?? c.isHost,
    startTime: patch.startTime !== undefined ? patch.startTime : c.startTime,
    tip: patch.tip !== undefined ? patch.tip : c.tip,
    members: patch.members !== undefined ? patch.members : c.members,
    isMicEnabled: patch.isMicEnabled !== undefined ? patch.isMicEnabled : c.isMicEnabled,
    isCameraEnabled: patch.isCameraEnabled !== undefined ? patch.isCameraEnabled : c.isCameraEnabled,
    isFrontCamera: patch.isFrontCamera !== undefined ? patch.isFrontCamera : c.isFrontCamera,
    localHasAudio: patch.localHasAudio !== undefined ? patch.localHasAudio : c.localHasAudio,
    localHasVideo: patch.localHasVideo !== undefined ? patch.localHasVideo : c.localHasVideo,
    remoteHasAudio: patch.remoteHasAudio !== undefined ? patch.remoteHasAudio : c.remoteHasAudio,
    remoteHasVideo: patch.remoteHasVideo !== undefined ? patch.remoteHasVideo : c.remoteHasVideo
  };
  return out;
}

class RtcCallManagerImpl {
  private currentCall: CallInfo | null = null;
  private stateListeners: CallStateListener[] = [];
  private showFloating: boolean = false;
  private preferredAudioRoute: string = 'auto';
  private callingTimerId: number = -1;
  private connectingTimerId: number = -1;
  private heartbeatTimerId: number = -1;

  getCurrentCall(): CallInfo | null {
    return this.currentCall;
  }

  hasActiveCall(): boolean {
    const c = this.currentCall;
    return c != null && c.state !== 'ended';
  }

  isBusy(): boolean {
    const c = this.currentCall;
    if (!c) {
      return false;
    }
    return c.state === 'calling' || c.state === 'ringing' || c.state === 'connecting' || c.state === 'connected';
  }

  getShowFloating(): boolean {
    return this.showFloating;
  }

  setShowFloating(value: boolean): void {
    this.showFloating = value;
    this.notifyState();
  }

  getPreferredAudioRoute(): string {
    return this.preferredAudioRoute;
  }

  setPreferredAudioRoute(route: string): void {
    const r = route.trim();
    this.preferredAudioRoute = r.length > 0 ? r : 'auto';
    void applyPreferredAudioRoute(this.preferredAudioRoute);
  }

  addStateListener(cb: CallStateListener): void {
    if (this.stateListeners.indexOf(cb) < 0) {
      this.stateListeners.push(cb);
    }
  }

  removeStateListener(cb: CallStateListener): void {
    const i = this.stateListeners.indexOf(cb);
    if (i >= 0) {
      this.stateListeners.splice(i, 1);
    }
  }

  private notifyState(): void {
    const c = this.currentCall;
    GlobalStateManager.setCallBusy(c != null && c.state !== 'ended');
    this.stateListeners.forEach(l => l(c));
  }

  private clearTimers(): void {
    if (this.callingTimerId >= 0) {
      clearTimeout(this.callingTimerId);
      this.callingTimerId = -1;
    }
    if (this.connectingTimerId >= 0) {
      clearTimeout(this.connectingTimerId);
      this.connectingTimerId = -1;
    }
    if (this.heartbeatTimerId >= 0) {
      clearInterval(this.heartbeatTimerId);
      this.heartbeatTimerId = -1;
    }
  }

  private startPrivateHeartbeat(uid: number): void {
    this.stopHeartbeatOnly();
    const id = setInterval(() => {
      void rtcPrivateHeartbeatApi(uid);
    }, 15000);
    this.heartbeatTimerId = typeof id === 'number' ? id : -1;
  }

  private startGroupHeartbeat(groupId: number): void {
    this.stopHeartbeatOnly();
    const id = setInterval(() => {
      void rtcGroupHeartbeatApi(groupId);
    }, 15000);
    this.heartbeatTimerId = typeof id === 'number' ? id : -1;
  }

  private stopHeartbeatOnly(): void {
    if (this.heartbeatTimerId >= 0) {
      clearInterval(this.heartbeatTimerId);
      this.heartbeatTimerId = -1;
    }
  }

  private endCallClear(tip?: string | null): void {
    this.clearTimers();
    getWebRtcClient().dispose();
    if (tip != null && tip.length > 0) {
      log('RTC', tip);
    }
    this.currentCall = null;
    this.notifyState();
    void cancelIncomingCallNotification();
  }

  
  startCallLegacy(params: IStartCallLegacyParams): void {
    if (params.isGroup) {
      return;
    }
    void this.startPrivateCall({
      targetId: params.targetId,
      targetName: params.targetName,
      targetAvatar: params.targetAvatar,
      mode: params.mode
    });
  }

  
  async startPrivateCall(params: IStartPrivateParams): Promise<boolean> {
    if (this.isBusy() || GlobalStateManager.isCallBusy()) {
      return false;
    }
    const callId = `rtc_${Date.now()}_${params.targetId}`;
    const call: CallInfo = {
      callId,
      isGroup: false,
      targetId: params.targetId,
      targetName: params.targetName,
      targetAvatar: params.targetAvatar,
      mode: params.mode,
      state: 'calling',
      isIncoming: false,
      isHost: true,
      startTime: Date.now(),
      tip: null,
      isMicEnabled: true,
      isCameraEnabled: params.mode === 'video',
      isFrontCamera: true
    };
    this.currentCall = call;
    this.notifyState();
    const modeStr = params.mode === 'video' ? 'video' : 'voice';
    const res = await rtcPrivateSetupApi(params.targetId, modeStr);
    if (!isApiSuccess(res)) {
      this.endCallClear(res.message ?? '');
      return false;
    }
    getWebRtcClient().init(params.mode === 'video');
    void applyPreferredAudioRoute(this.preferredAudioRoute);
    this.startPrivateHeartbeat(params.targetId);
    this.armCallingTimeout();
    return true;
  }

  
  async startGroupCallHttp(
    groupId: number,
    groupName: string,
    groupAvatar: string | null,
    userInfos: GroupSetupUserInfoBody[],
    mode: CallMode
  ): Promise<boolean> {
    if (this.isBusy() || GlobalStateManager.isCallBusy()) {
      return false;
    }
    const callId = `rtc_g_${Date.now()}_${groupId}`;
    const members: GroupCallMember[] = [];
    for (let i = 0; i < userInfos.length; i++) {
      members.push(mapSetupUserToGroupMember(userInfos[i]));
    }
    const call: CallInfo = {
      callId,
      isGroup: true,
      targetId: groupId,
      targetName: groupName,
      targetAvatar: groupAvatar,
      mode,
      state: 'calling',
      isIncoming: false,
      isHost: true,
      startTime: Date.now(),
      tip: null,
      members: members,
      isMicEnabled: true,
      isCameraEnabled: mode === 'video',
      isFrontCamera: true
    };
    this.currentCall = call;
    this.notifyState();
    const setupBody: GroupSetupRequestBody = { groupId: groupId, userInfos: userInfos };
    const res = await rtcGroupSetupApi(setupBody);
    if (!isApiSuccess(res)) {
      this.endCallClear(res.message ?? '');
      return false;
    }
    getWebRtcClient().init(mode === 'video');
    void applyPreferredAudioRoute(this.preferredAudioRoute);
    this.armCallingTimeout();
    return true;
  }

  
  enterGroupCallAsCallee(
    groupId: number,
    groupName: string,
    groupAvatar: string | null,
    inviterId: number,
    inviterName: string,
    inviterAvatar: string,
    initialMembers: GroupCallMember[],
    mode: CallMode
  ): void {
    if (this.isBusy() && !(this.currentCall != null && this.currentCall.isGroup && this.currentCall.targetId === groupId)) {
      return;
    }
    if (this.currentCall != null && this.currentCall.isGroup && this.currentCall.targetId === groupId) {
      return;
    }
    const callId = `rtc_g_in_${Date.now()}_${groupId}`;
    let members = initialMembers.slice();
    if (inviterId > 0 && !members.some(m => m.id === inviterId)) {
      const inviterRow: GroupCallMember = {
        id: inviterId,
        nickName: inviterName.length > 0 ? inviterName : `用户${inviterId}`,
        headImage: inviterAvatar,
        isMuted: false,
        isCameraOn: false
      };
      const withInviter: GroupCallMember[] = [inviterRow];
      for (let i = 0; i < members.length; i++) {
        withInviter.push(members[i]);
      }
      members = withInviter;
    }
    const uid = TokenManager.getUserId();
    if (!members.some(m => m.id === uid)) {
      let meName = '我';
      try {
        const ctx = getAppContext();
        if (ctx && ctx.resourceManager) {
          meName = ctx.resourceManager.getStringSync($r('app.string.group_me').id);
        }
      } catch (_) {
      }
      const selfRow: GroupCallMember = {
        id: uid,
        nickName: meName,
        headImage: '',
        isMuted: false,
        isCameraOn: false
      };
      members.push(selfRow);
    }
    const calleeCall: CallInfo = {
      callId,
      isGroup: true,
      targetId: groupId,
      targetName: groupName,
      targetAvatar: groupAvatar,
      mode,
      state: 'ringing',
      isIncoming: true,
      isHost: false,
      startTime: Date.now(),
      tip: null,
      members: members,
      isMicEnabled: true,
      isCameraEnabled: false,
      isFrontCamera: true
    };
    this.currentCall = calleeCall;
    this.notifyState();
  }

  
  bindOngoingGroupCall(groupId: number, groupName: string, groupAvatar: string | null, mode: CallMode,
    participants: GroupCallMember[]): void {
    const callId = `rtc_g_join_${Date.now()}_${groupId}`;
    const joinCall: CallInfo = {
      callId,
      isGroup: true,
      targetId: groupId,
      targetName: groupName,
      targetAvatar: groupAvatar,
      mode,
      state: 'connected',
      isIncoming: false,
      isHost: false,
      startTime: Date.now(),
      tip: null,
      members: participants,
      isMicEnabled: true,
      isCameraEnabled: mode === 'video',
      isFrontCamera: true
    };
    this.currentCall = joinCall;
    this.notifyState();
    this.startGroupHeartbeat(groupId);
  }

  private armCallingTimeout(): void {
    if (this.callingTimerId >= 0) {
      clearTimeout(this.callingTimerId);
    }
    const tid = setTimeout(() => {
      const c = this.currentCall;
      if (c != null && c.state === 'calling') {
        if (c.isGroup) {
          void rtcGroupCancelApi(c.targetId);
        } else {
          void rtcPrivateFailedApi(c.targetId, 'timeout');
        }
        this.clearCallOnly();
      }
    }, CALLING_TIMEOUT_MS);
    this.callingTimerId = typeof tid === 'number' ? tid : -1;
  }

  private armConnectingTimeout(uidOrGroup: number, isGroup: boolean): void {
    if (this.connectingTimerId >= 0) {
      clearTimeout(this.connectingTimerId);
    }
    const tid = setTimeout(() => {
      const c = this.currentCall;
      if (c != null && c.state === 'connecting') {
        if (isGroup) {
          void rtcGroupQuitApi(uidOrGroup);
        } else {
          void rtcPrivateFailedApi(uidOrGroup, 'connect_timeout');
        }
        this.clearCallOnly();
      }
    }, CONNECTING_TIMEOUT_MS);
    this.connectingTimerId = typeof tid === 'number' ? tid : -1;
  }

  private clearCallOnly(): void {
    this.clearTimers();
    getWebRtcClient().dispose();
    this.currentCall = null;
    this.notifyState();
    void cancelIncomingCallNotification();
  }

  
  dispatchRtcMessage(payload: RtcMessagePayload): void {
    this.preprocessIncomingNavigation(payload);
    this.handleRtcMessage(payload);
  }

  private preprocessIncomingNavigation(payload: RtcMessagePayload): void {
    const t = payload.type as number;
    const selfSend = payload.selfSend === true;
    if (t === MessageType.RTC_GROUP_INFO) {
      return;
    }
    
    if ((t === MessageType.RTC_SETUP_VOICE || t === MessageType.RTC_SETUP_VIDEO) && !selfSend) {
      const peer = payload.sendId ?? 0;
      if (peer > 0 && (this.isBusy() || GlobalStateManager.isCallBusy())) {
        const mode = t === MessageType.RTC_SETUP_VIDEO ? 'video' : 'voice';
        void rtcPrivateRejectApi(peer);
        return;
      }
    }
    
    if ((t === MessageType.RTC_GROUP_SETUP || t === MessageType.RTC_GROUP_INVITE) && !selfSend) {
      const gid = payload.groupId ?? 0;
      if (gid <= 0) {
        return;
      }
      if (this.isBusy() || GlobalStateManager.isCallBusy()) {
        void rtcGroupRejectApi(gid);
        return;
      }
      const snap: IncomingGroupCallSnapshot = {
        groupId: gid,
        inviterId: payload.sendId ?? 0,
        inviterName: payload.sendNickName ?? '',
        inviterAvatar: payload.headImage ?? null,
        memberInfosJson: payload.content
      };
      GlobalStateManager.stashIncomingGroupCall(snap);
      GlobalStateManager.emitOpenGroupCall();
    }
  }

  
  handleRtcMessage(payload: RtcMessagePayload): void {
    const t = payload.type as number;
    const selfSend = payload.selfSend === true;

    if (t === MessageType.RTC_SETUP_VOICE || t === MessageType.RTC_SETUP_VIDEO) {
      if (!selfSend) {
        this.onPrivateSetupIncoming(payload, t === MessageType.RTC_SETUP_VIDEO);
      }
      return;
    }
    if (t === MessageType.RTC_GROUP_SETUP || t === MessageType.RTC_GROUP_INVITE) {
      return;
    }

    const c = this.currentCall;
    if (t >= MessageType.RTC_GROUP_SETUP && t <= MessageType.RTC_GROUP_INFO) {
      this.handleGroupWs(payload);
      return;
    }

    if (!c || c.isGroup) {
      return;
    }
    const sendId = payload.sendId ?? 0;
    if (sendId !== c.targetId && sendId !== TokenManager.getUserId()) {
      return;
    }

    if (t === MessageType.RTC_ACCEPT) {
      if (selfSend) {
        this.clearCallOnly();
        return;
      }
      this.onPrivatePeerAccepted();
      return;
    }
    if (t === MessageType.RTC_REJECT) {
      this.clearCallOnly();
      return;
    }
    if (t === MessageType.RTC_CANCEL) {
      this.clearCallOnly();
      return;
    }
    if (t === MessageType.RTC_FAILED) {
      this.clearCallOnly();
      return;
    }
    if (t === MessageType.RTC_HANDUP) {
      this.clearCallOnly();
      return;
    }
    if (t === MessageType.RTC_OFFER) {
      const offer = parseSdp(payload.content);
      if (offer) {
        this.onPrivateOffer(offer);
      }
      return;
    }
    if (t === MessageType.RTC_ANSWER) {
      const answer = parseSdp(payload.content);
      if (answer) {
        getWebRtcClient().setRemoteDescription(answer);
        this.setConnectedPrivate();
      }
      return;
    }
    if (t === MessageType.RTC_CANDIDATE) {
      const cand = parseCandidate(payload.content);
      if (cand) {
        getWebRtcClient().addIceCandidate(cand);
      }
    }
  }

  private onPrivateSetupIncoming(payload: RtcMessagePayload, isVideo: boolean): void {
    if (this.isBusy() || GlobalStateManager.isCallBusy()) {
      return;
    }
    const peer = payload.sendId ?? 0;
    const nick = (payload.sendNickName ?? '').trim();
    const avatar = payload.headImage ?? null;
    const call: CallInfo = {
      callId: `rtc_in_${Date.now()}_${peer}`,
      isGroup: false,
      targetId: peer,
      targetName: nick,
      targetAvatar: avatar,
      mode: isVideo ? 'video' : 'voice',
      state: 'ringing',
      isIncoming: true,
      isHost: false,
      startTime: Date.now(),
      tip: null,
      isMicEnabled: true,
      isCameraEnabled: isVideo,
      isFrontCamera: true
    };
    this.currentCall = call;
    this.notifyState();
    
    GlobalStateManager.emitOpenPrivateCall();
    if (!getIsForeground()) {
      const ctx = getAppContext() as common.UIAbilityContext | null;
      if (ctx) {
        try {
          const title = isVideo ?
            ctx.resourceManager.getStringSync($r('app.string.video_call_title').id) :
            ctx.resourceManager.getStringSync($r('app.string.voice_call_title').id);
          const body = (payload.sendNickName ?? '') + ' ' +
            ctx.resourceManager.getStringSync($r('app.string.incoming_call').id);
          void publishIncomingCallNotification(ctx, title, body);
        } catch {
          
        }
      }
    }
  }

  private bindPrivateMediaCallbacks(): void {
    const client = getWebRtcClient();
    client.setOnLocalMediaReady((hasAudio: boolean, hasVideo: boolean) => {
      const cc = this.currentCall;
      if (!cc || cc.isGroup) {
        return;
      }
      cc.localHasAudio = hasAudio;
      cc.localHasVideo = hasVideo;
      this.notifyState();
    });
    client.setOnRemoteMediaReady((hasAudio: boolean, hasVideo: boolean) => {
      const cc = this.currentCall;
      if (!cc || cc.isGroup) {
        return;
      }
      cc.remoteHasAudio = hasAudio;
      cc.remoteHasVideo = hasVideo;
      this.notifyState();
    });
    client.setOnIceCandidate((candidate: IceCandidateInfo) => {
      const cc = this.currentCall;
      if (!cc || cc.isGroup) {
        return;
      }
      if (cc.state === 'connecting' || cc.state === 'connected') {
        void sendPrivateCandidateApi(cc.targetId, candidate);
      }
    });
    client.setOnConnectionStateChange((state: string) => {
      if (state === 'connected' || state === 'completed') {
        this.setConnectedPrivate();
      }
    });
  }

  private onPrivatePeerAccepted(): void {
    const c = this.currentCall;
    if (!c || c.isGroup || c.state !== 'calling') {
      return;
    }
    if (this.callingTimerId >= 0) {
      clearTimeout(this.callingTimerId);
      this.callingTimerId = -1;
    }
    this.currentCall = copyCall(c, { state: 'connecting', tip: null });
    this.notifyState();
    const client = getWebRtcClient();
    client.init(c.mode === 'video');
    void applyPreferredAudioRoute(this.preferredAudioRoute);
    this.bindPrivateMediaCallbacks();
    client.createOffer((offer: SdpInfo) => {
      void sendPrivateOfferApi(c.targetId, offer);
    });
    this.armConnectingTimeout(c.targetId, false);
  }

  private onPrivateOffer(offer: SdpInfo): void {
    const c = this.currentCall;
    if (!c || c.isGroup) {
      return;
    }
    if (c.state !== 'connecting' && c.state !== 'ringing') {
      return;
    }
    const client = getWebRtcClient();
    client.init(c.mode === 'video');
    void applyPreferredAudioRoute(this.preferredAudioRoute);
    this.bindPrivateMediaCallbacks();
    client.createAnswer(offer, (answer: SdpInfo) => {
      void sendPrivateAnswerApi(c.targetId, answer);
    });
  }

  private setConnectedPrivate(): void {
    const c = this.currentCall;
    if (!c || c.isGroup) {
      return;
    }
    if (this.connectingTimerId >= 0) {
      clearTimeout(this.connectingTimerId);
      this.connectingTimerId = -1;
    }
    this.currentCall = copyCall(c, { state: 'connected', tip: null, startTime: Date.now() });
    this.notifyState();
    this.startPrivateHeartbeat(c.targetId);
  }

  
  private handleGroupWs(payload: RtcMessagePayload): void {
    const c = this.currentCall;
    const gid = payload.groupId ?? 0;
    if (!c || !c.isGroup || c.targetId !== gid) {
      return;
    }
    const t = payload.type as number;
    const selfSend = payload.selfSend === true;
    if (t === MessageType.RTC_GROUP_ACCEPT) {
      if (selfSend) {
        return;
      }
      this.onGroupAccept(payload);
      return;
    }
    if (t === MessageType.RTC_GROUP_REJECT) {
      this.removeGroupMember(payload.sendId ?? 0);
      return;
    }
    if (t === MessageType.RTC_GROUP_FAILED) {
      this.onGroupFailed(payload.content);
      return;
    }
    if (t === MessageType.RTC_GROUP_CANCEL) {
      this.clearCallOnly();
      return;
    }
    if (t === MessageType.RTC_GROUP_QUIT) {
      this.removeGroupMember(payload.sendId ?? 0);
      return;
    }
    if (t === MessageType.RTC_GROUP_JOIN) {
      this.onGroupJoin(payload);
      return;
    }
    if (t === MessageType.RTC_GROUP_OFFER) {
      this.onGroupOffer(payload);
      return;
    }
    if (t === MessageType.RTC_GROUP_ANSWER) {
      this.onGroupAnswer(payload);
      return;
    }
    if (t === MessageType.RTC_GROUP_CANDIDATE) {
      this.onGroupCandidate(payload);
      return;
    }
    if (t === MessageType.RTC_GROUP_DEVICE) {
      this.onGroupDevice(payload);
    }
  }

  private onGroupAccept(payload: RtcMessagePayload): void {
    const c = this.currentCall;
    if (!c || !c.isGroup) {
      return;
    }
    const userId = payload.sendId ?? 0;
    this.mergeGroupMember(userId, payload.sendNickName, payload.headImage);
    if (c.isHost && c.state !== 'connected') {
      this.currentCall = copyCall(c, { state: 'connected', tip: null, startTime: Date.now() });
      this.notifyState();
      if (this.callingTimerId >= 0) {
        clearTimeout(this.callingTimerId);
        this.callingTimerId = -1;
      }
      this.startGroupHeartbeat(c.targetId);
    }
    const uid = TokenManager.getUserId();
    let shouldConnect = c.isHost === true;
    try {
      const raw = payload.content ?? '[]';
      const arr = JSON.parse(raw) as object;
      if (Array.isArray(arr)) {
        const ids: number[] = [];
        for (let i = 0; i < arr.length; i++) {
          const v = arr[i] as number;
          if (typeof v === 'number') {
            ids.push(v);
          }
        }
        shouldConnect = ids.indexOf(uid) >= 0;
      }
    } catch (_) {
    }
    if (shouldConnect && userId > 0 && userId !== uid) {
      getWebRtcClient().createOffer((offer: SdpInfo) => {
        const body: GroupSdpRequestBody = {
          groupId: c.targetId,
          userId: userId,
          offer: JSON.stringify(offer)
        };
        void rtcGroupOfferApi(body);
      });
    }
  }

  private onGroupJoin(payload: RtcMessagePayload): void {
    const c = this.currentCall;
    if (!c || !c.isGroup) {
      return;
    }
    const userId = payload.sendId ?? 0;
    let nick = payload.sendNickName ?? '';
    let head = payload.headImage ?? '';
    try {
      if (payload.content != null && payload.content.length > 0) {
        const o = JSON.parse(payload.content) as Record<string, string | number>;
        nick = (o['nickName'] as string) ?? nick;
        head = (o['headImage'] as string) ?? head;
      }
    } catch (_) {
    }
    this.mergeGroupMember(userId, nick, head);
    const uid = TokenManager.getUserId();
    if (userId > 0 && userId !== uid) {
      getWebRtcClient().createOffer((offer: SdpInfo) => {
        const body: GroupSdpRequestBody = {
          groupId: c.targetId,
          userId: userId,
          offer: JSON.stringify(offer)
        };
        void rtcGroupOfferApi(body);
      });
    }
  }

  private onGroupOffer(payload: RtcMessagePayload): void {
    const c = this.currentCall;
    if (!c || !c.isGroup) {
      return;
    }
    const from = payload.sendId ?? 0;
    const offer = parseSdp(payload.content);
    if (!offer || from <= 0) {
      return;
    }
    getWebRtcClient().createAnswer(offer, (answer: SdpInfo) => {
      const body: GroupSdpRequestBody = {
        groupId: c.targetId,
        userId: from,
        answer: JSON.stringify(answer)
      };
      void rtcGroupAnswerApi(body);
    });
  }

  private onGroupAnswer(payload: RtcMessagePayload): void {
    const c = this.currentCall;
    if (!c || !c.isGroup) {
      return;
    }
    const from = payload.sendId ?? 0;
    const answer = parseSdp(payload.content);
    if (answer && from > 0) {
      getWebRtcClient().setRemoteDescription(answer);
    }
  }

  private onGroupCandidate(payload: RtcMessagePayload): void {
    const c = this.currentCall;
    if (!c || !c.isGroup) {
      return;
    }
    const cand = parseCandidate(payload.content);
    if (cand) {
      getWebRtcClient().addIceCandidate(cand);
    }
  }

  private onGroupDevice(payload: RtcMessagePayload): void {
    const c = this.currentCall;
    if (!c || !c.isGroup || !c.members) {
      return;
    }
    try {
      const o = JSON.parse(payload.content ?? '{}') as Record<string, boolean>;
      const micOn = o['isMicroPhone'] !== false;
      const camOn = o['isCamera'] === true;
      const mid = payload.sendId ?? 0;
      const next: GroupCallMember[] = [];
      for (let i = 0; i < c.members.length; i++) {
        const m = c.members[i];
        if (m.id === mid) {
          const updated: GroupCallMember = {
            id: m.id,
            nickName: m.nickName,
            headImage: m.headImage,
            isMuted: !micOn,
            isCameraOn: camOn
          };
          next.push(updated);
        } else {
          next.push(m);
        }
      }
      this.currentCall = copyCall(c, { members: next });
      this.notifyState();
    } catch (_) {
    }
  }

  private onGroupFailed(content: string | undefined): void {
    try {
      const o = JSON.parse(content ?? '{}') as Record<string, Object>;
      const uid = TokenManager.getUserId();
      const ids = o['userIds'] as number[] | undefined;
      if (Array.isArray(ids) && ids.indexOf(uid) >= 0) {
        this.clearCallOnly();
        return;
      }
      if (Array.isArray(ids)) {
        for (let i = 0; i < ids.length; i++) {
          this.removeGroupMember(ids[i]);
        }
      }
    } catch (_) {
    }
  }

  private mergeGroupMember(id: number, nick: string | undefined, head: string | null | undefined): void {
    const c = this.currentCall;
    if (!c || !c.isGroup) {
      return;
    }
    let list = (c.members ?? []).slice();
    const name = (nick != null && nick.length > 0) ? nick : `用户${id}`;
    const avatar = (head != null && head.length > 0) ? head : '';
    const idx = list.findIndex(m => m.id === id);
    const item: GroupCallMember = {
      id: id,
      nickName: name,
      headImage: avatar,
      isMuted: false,
      isCameraOn: false
    };
    if (idx >= 0) {
      list[idx] = item;
    } else if (list.length < MAX_GROUP_MEMBERS) {
      list.push(item);
    }
    this.currentCall = copyCall(c, { members: list });
    this.notifyState();
  }

  private removeGroupMember(id: number): void {
    const c = this.currentCall;
    if (!c || !c.members) {
      return;
    }
    const next = c.members.filter(m => m.id !== id);
    this.currentCall = copyCall(c, { members: next });
    this.notifyState();
  }

  
  async accept(): Promise<void> {
    const c = this.currentCall;
    if (!c || c.state !== 'ringing') {
      return;
    }
    if (c.isGroup) {
      const res = await rtcGroupAcceptApi(c.targetId);
      if (!isApiSuccess(res)) {
        this.endCallClear(res.message ?? '');
        return;
      }
      void cancelIncomingCallNotification();
      getWebRtcClient().init(c.mode === 'video');
      void applyPreferredAudioRoute(this.preferredAudioRoute);
      this.currentCall = copyCall(c, { state: 'connected', tip: null, startTime: Date.now() });
      this.notifyState();
      this.startGroupHeartbeat(c.targetId);
      return;
    }
    const res = await rtcPrivateAcceptApi(c.targetId);
    if (!isApiSuccess(res)) {
      this.endCallClear(res.message ?? '');
      return;
    }
    void cancelIncomingCallNotification();
    this.currentCall = copyCall(c, { state: 'connecting', tip: null });
    this.notifyState();
    const client = getWebRtcClient();
    client.init(c.mode === 'video');
    void applyPreferredAudioRoute(this.preferredAudioRoute);
    this.bindPrivateMediaCallbacks();
    this.armConnectingTimeout(c.targetId, false);
  }

  
  async hangup(): Promise<void> {
    const c = this.currentCall;
    if (!c) {
      return;
    }
    const ringing = c.state === 'ringing';
    const uid = TokenManager.getUserId();
    this.clearTimers();
    if (c.isGroup) {
      if (ringing) {
        await rtcGroupRejectApi(c.targetId);
      } else if (c.isHost === true && (c.state === 'calling' || c.state === 'connecting')) {
        await rtcGroupCancelApi(c.targetId);
      } else {
        await rtcGroupQuitApi(c.targetId);
      }
    } else {
      if (ringing) {
        await rtcPrivateRejectApi(c.targetId);
      } else if (c.state === 'calling' && c.isHost) {
        await rtcPrivateCancelApi(c.targetId);
      } else {
        await rtcPrivateHandupApi(c.targetId);
      }
    }
    getWebRtcClient().dispose();
    this.currentCall = null;
    this.notifyState();
    void cancelIncomingCallNotification();
  }

  
  cancelPrivateOutgoing(): void {
    void this.hangup();
  }

  toggleMic(): void {
    const c = this.currentCall;
    if (!c || c.state !== 'connected') {
      return;
    }
    const next = !(c.isMicEnabled !== false);
    this.currentCall = copyCall(c, { isMicEnabled: next });
    this.syncGroupDeviceIfNeeded();
    this.notifyState();
  }

  toggleCamera(): void {
    const c = this.currentCall;
    if (!c || c.state !== 'connected' || c.mode !== 'video') {
      return;
    }
    const next = !(c.isCameraEnabled === true);
    this.currentCall = copyCall(c, { isCameraEnabled: next });
    this.syncGroupDeviceIfNeeded();
    this.notifyState();
  }

  switchCamera(): void {
    const c = this.currentCall;
    if (!c) {
      return;
    }
    this.currentCall = copyCall(c, { isFrontCamera: !(c.isFrontCamera !== false) });
    this.notifyState();
  }

  private syncGroupDeviceIfNeeded(): void {
    const c = this.currentCall;
    if (!c || !c.isGroup || c.state !== 'connected') {
      return;
    }
    const deviceBody: GroupDeviceRequestBody = {
      groupId: c.targetId,
      isCamera: c.isCameraEnabled === true,
      isMicroPhone: c.isMicEnabled !== false,
      isShareScreen: false
    };
    void rtcGroupDeviceApi(deviceBody);
  }
}

export const RtcCallManager = new RtcCallManagerImpl();

let rtcHandlerRegistered: boolean = false;

export function registerRtcMessageHandler(): void {
  if (rtcHandlerRegistered) {
    return;
  }
  rtcHandlerRegistered = true;
  GlobalStateManager.addRtcMessageListener((payload: RtcMessagePayload) => {
    RtcCallManager.dispatchRtcMessage(payload);
  });
}
