
import type { SdpInfo, IceCandidateInfo } from '../data/api/RtcApi';
import { WebRtcOhosClient } from './WebRtcOhosClient';

export type ConnectionState = 'new' | 'connecting' | 'connected' | 'disconnected' | 'failed' | 'closed';

export interface IWebRtcClient {
  
  init(isVideo: boolean): void;
  
  dispose(): void;
  
  createOffer(callback: (offer: SdpInfo) => void): void;
  
  createAnswer(offer: SdpInfo, callback: (answer: SdpInfo) => void): void;
  
  setRemoteDescription(sdp: SdpInfo): void;
  
  addIceCandidate(candidate: IceCandidateInfo): void;
  
  setOnIceCandidate(callback: (candidate: IceCandidateInfo) => void): void;
  
  setOnConnectionStateChange(callback: (state: ConnectionState) => void): void;

  
  setOnLocalMediaReady(callback: (hasAudio: boolean, hasVideo: boolean) => void): void;
  
  setOnRemoteMediaReady(callback: (hasAudio: boolean, hasVideo: boolean) => void): void;

  
  bindVideoSurface(isLocal: boolean, surfaceId: string): void;
}


let currentClient: IWebRtcClient = new WebRtcOhosClient();

export function getWebRtcClient(): IWebRtcClient {
  return currentClient;
}


export function setWebRtcClient(client: IWebRtcClient): void {
  currentClient = client;
}

