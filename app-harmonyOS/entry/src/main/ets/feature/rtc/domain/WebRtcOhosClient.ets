
import type { SdpInfo, IceCandidateInfo } from '../data/api/RtcApi';
import type { IWebRtcClient, ConnectionState } from './WebRtcClient';

export class WebRtcOhosClient implements IWebRtcClient {
  private iceCb: ((c: IceCandidateInfo) => void) | null = null;
  private stateCb: ((s: ConnectionState) => void) | null = null;
  private localReadyCb: ((hasAudio: boolean, hasVideo: boolean) => void) | null = null;
  private remoteReadyCb: ((hasAudio: boolean, hasVideo: boolean) => void) | null = null;
  private isVideo: boolean = false;

  init(isVideo: boolean): void {
    this.isVideo = isVideo;
    if (this.stateCb) this.stateCb('new');
    if (this.localReadyCb) this.localReadyCb(true, isVideo);
    if (this.remoteReadyCb) this.remoteReadyCb(false, false);
  }

  dispose(): void {
    if (this.stateCb) this.stateCb('closed');
  }

  createOffer(callback: (offer: SdpInfo) => void): void {
    callback({ type: 'offer', sdp: '' });
  }

  createAnswer(_offer: SdpInfo, callback: (answer: SdpInfo) => void): void {
    callback({ type: 'answer', sdp: '' });
  }

  setRemoteDescription(_sdp: SdpInfo): void {
  }

  addIceCandidate(_candidate: IceCandidateInfo): void {
  }

  setOnIceCandidate(callback: (candidate: IceCandidateInfo) => void): void {
    this.iceCb = callback;
    void this.iceCb;
  }

  setOnConnectionStateChange(callback: (state: ConnectionState) => void): void {
    this.stateCb = callback;
  }

  setOnLocalMediaReady(callback: (hasAudio: boolean, hasVideo: boolean) => void): void {
    this.localReadyCb = callback;
  }

  setOnRemoteMediaReady(callback: (hasAudio: boolean, hasVideo: boolean) => void): void {
    this.remoteReadyCb = callback;
  }

  bindVideoSurface(_isLocal: boolean, _surfaceId: string): void {
  }
}

