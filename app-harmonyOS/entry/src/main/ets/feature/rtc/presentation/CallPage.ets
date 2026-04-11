
import type { CallInfo } from '../domain/RtcCallManager';
import { RtcCallManager } from '../domain/RtcCallManager';
import { AvatarImage } from '../../../core/ui/component/AvatarImage';

function formatDuration(seconds: number): string {
  const m = Math.floor(seconds / 60);
  const s = seconds % 60;
  return (m < 10 ? '0' : '') + m + ':' + (s < 10 ? '0' : '') + s;
}

@Component
export struct CallPage {
  callInfo: CallInfo | null = null;
  durationTick: number = 0;
  onAccept: () => void = () => {};
  onHangup: () => void = () => {};
  onExpand: () => void = () => {};
  onMinimize: () => void = () => {};
  isFloating: boolean = false;

  private displayName(c: CallInfo): string {
    const n = (typeof c.targetName === 'string') ? c.targetName.trim() : '';
    if (n.length > 0) {
      return n;
    }
    return c.targetId > 0 ? String(c.targetId) : '';
  }

  private getStatusResource(c: CallInfo): Resource | null {
    if (c.state === 'ringing' && c.isIncoming) return $r('app.string.incoming_call');
    if (c.state === 'calling') return $r('app.string.calling');
    if (c.state === 'connecting') return $r('app.string.connecting');
    return null;
  }

  private getDurationText(c: CallInfo): string {
    if (c.state !== 'connected') return '';
    const sec = Math.floor((Date.now() - c.startTime) / 1000);
    return formatDuration(sec);
  }

  build() {
    Column() {
      Stack() {
        if (this.callInfo == null) {
          Column();
        } else if (this.isFloating) {
          Row() {
            Text(this.displayName(this.callInfo))
              .fontSize(14)
              .fontColor($r('app.color.call_text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1);
            Text(this.callInfo.mode === 'video' ? $r('app.string.video') : $r('app.string.voice_call'))
              .fontSize(12)
              .fontColor($r('app.color.call_text_secondary'));
            Button($r('app.string.hangup'))
              .fontSize(12)
              .height(32)
              .onClick(() => { this.onHangup(); });
          }
          .width('100%')
          .height(48)
          .padding({ left: 12, right: 12 })
          .backgroundColor($r('app.color.call_floating_bar_background'))
          .onClick(() => { this.onExpand(); });
        } else {
          Column() {
            if (this.callInfo.state === 'connected' && this.callInfo.mode === 'video') {
              Stack({ alignContent: Alignment.TopEnd }) {
                Column() {
                  Text($r('app.string.remote_video'))
                    .fontSize(14)
                    .fontColor($r('app.color.call_text_secondary'));
                }
                .width('100%')
                .layoutWeight(1)
                .justifyContent(FlexAlign.Center)
                .backgroundColor($r('app.color.call_floating_bar_background'));
                Column() {
                  Text($r('app.string.local_video'))
                    .fontSize(12)
                    .fontColor($r('app.color.call_text_secondary'));
                }
                .width(120)
                .height(160)
                .margin(12)
                .backgroundColor($r('app.color.call_floating_bar_background'))
                .justifyContent(FlexAlign.Center);
              }
              .width('100%')
              .layoutWeight(1);
            } else {
              Column() {
                AvatarImage({ url: this.callInfo.targetAvatar, avatarSize: 150 });
                Text(this.displayName(this.callInfo))
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.call_text_primary'))
                  .margin({ top: 20 });
              }
              .layoutWeight(1)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .width('100%');
            }
            if (this.callInfo.tip != null && this.callInfo.tip.length > 0) {
              Text(this.callInfo.tip)
                .fontSize(16)
                .fontColor($r('app.color.call_text_primary'))
                .textAlign(TextAlign.Center)
                .padding({ left: 20, right: 20, top: 12, bottom: 12 })
                .backgroundColor($r('app.color.overlay_scrim'))
                .borderRadius(8)
                .margin({ top: 8 });
            }
            if (this.getStatusResource(this.callInfo) != null) {
              Text(this.getStatusResource(this.callInfo)!)
                .fontSize(14)
                .fontColor($r('app.color.call_text_tertiary'))
                .margin({ top: 8 });
            } else if (this.callInfo.state === 'connected') {
              Text(this.getDurationText(this.callInfo))
                .fontSize(14)
                .fontColor($r('app.color.call_text_tertiary'))
                .margin({ top: 8 });
            }
            if (this.callInfo.state === 'ringing' && this.callInfo.isIncoming) {
              Row() {
                Button($r('app.string.reject'))
                  .fontSize(16)
                  .backgroundColor($r('app.color.button_danger'))
                  .width(120)
                  .height(44)
                  .margin(12)
                  .onClick(() => { this.onHangup(); });
                Button($r('app.string.accept'))
                  .fontSize(16)
                  .backgroundColor($r('app.color.button_success'))
                  .width(120)
                  .height(44)
                  .margin(12)
                  .onClick(() => { this.onAccept(); });
              }
              .justifyContent(FlexAlign.Center)
              .margin({ top: 24, bottom: 60 });
            } else if (this.callInfo.state === 'calling' && this.callInfo.isHost !== false) {
              Row() {
                Button($r('app.string.cancel'))
                  .fontSize(16)
                  .backgroundColor($r('app.color.button_danger'))
                  .width(120)
                  .height(56)
                  .borderRadius(28)
                  .onClick(() => { this.onHangup(); });
              }
              .justifyContent(FlexAlign.Center)
              .margin({ top: 24, bottom: 60 });
            } else if (this.callInfo.state === 'connected') {
              Column({ space: 12 }) {
                if (this.callInfo.mode === 'video') {
                  Row({ space: 12 }) {
                    Button($r('app.string.call_toggle_mic'))
                      .fontSize(13)
                      .fontColor(Color.White)
                      .backgroundColor($r('app.color.call_control_grey'))
                      .height(48)
                      .layoutWeight(1)
                      .onClick(() => { RtcCallManager.toggleMic(); });
                    Button($r('app.string.call_toggle_camera'))
                      .fontSize(13)
                      .fontColor(Color.White)
                      .backgroundColor($r('app.color.call_control_grey'))
                      .height(48)
                      .layoutWeight(1)
                      .onClick(() => { RtcCallManager.toggleCamera(); });
                  }
                  .width('100%')
                  .padding({ left: 24, right: 24 });
                } else {
                  Row() {
                    Button($r('app.string.call_toggle_mic'))
                      .fontSize(13)
                      .fontColor(Color.White)
                      .backgroundColor($r('app.color.call_control_grey'))
                      .height(48)
                      .width('60%')
                      .onClick(() => { RtcCallManager.toggleMic(); });
                  }
                  .width('100%')
                  .justifyContent(FlexAlign.Center);
                }
                Row() {
                  Button($r('app.string.minimize'))
                    .fontSize(14)
                    .height(40)
                    .margin(8)
                    .onClick(() => { this.onMinimize(); });
                  Button($r('app.string.hangup'))
                    .fontSize(16)
                    .width(120)
                    .height(56)
                    .borderRadius(28)
                    .backgroundColor($r('app.color.button_danger'))
                    .margin(8)
                    .onClick(() => { this.onHangup(); });
                }
                .justifyContent(FlexAlign.Center);
              }
              .width('100%')
              .margin({ bottom: 48, top: 12 });
            } else {
              Row() {
                Button($r('app.string.minimize'))
                  .fontSize(14)
                  .height(40)
                  .margin(12)
                  .onClick(() => { this.onMinimize(); });
                Button($r('app.string.hangup'))
                  .fontSize(16)
                  .width(120)
                  .height(44)
                  .margin(24)
                  .backgroundColor($r('app.color.button_danger'))
                  .onClick(() => { this.onHangup(); });
              }
              .justifyContent(FlexAlign.Center)
              .margin({ bottom: 40 });
            }
          }
          .width('100%')
          .height('100%')
          .padding({ top: 48 })
          .backgroundColor($r('app.color.call_gradient_top'));
        }
      }
      .width('100%')
      .layoutWeight(1)
      .alignContent(Alignment.Top);
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.call_screen_background'));
  }
}
