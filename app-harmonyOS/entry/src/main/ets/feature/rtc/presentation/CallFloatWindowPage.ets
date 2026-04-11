
import type { CallInfo } from '../domain/RtcCallManager';
import { RtcCallManager } from '../domain/RtcCallManager';
import { GlobalStateManager } from '../../../core/common/state/GlobalStateManager';
import { hideCallFloatWindow, moveCallFloatWindowBy, snapCallFloatWindowToEdge } from '../system/FloatCallWindowManager';
import { AvatarImage } from '../../../core/ui/component/AvatarImage';

@Entry
@Component
struct CallFloatWindowPage {
  @State callInfo: CallInfo | null = null;
  private lastX: number = 0;
  private lastY: number = 0;
  private dragDistance: number = 0;
  private dragging: boolean = false;
  private readonly callStateCb = (info: CallInfo | null): void => {
    this.callInfo = info;
  };

  aboutToAppear(): void {
    this.callInfo = RtcCallManager.getCurrentCall();
    RtcCallManager.addStateListener(this.callStateCb);
  }

  aboutToDisappear(): void {
    RtcCallManager.removeStateListener(this.callStateCb);
  }

  build() {
    Row() {
      AvatarImage({
        url: this.callInfo?.targetAvatar ?? null,
        name: String(this.callInfo?.targetName ?? ''),
        avatarSize: 32
      })
        .margin({ right: 10 });
      Column() {
        Text(String(this.callInfo?.targetName ?? '').trim().length > 0
          ? String(this.callInfo?.targetName ?? '').trim()
          : (this.callInfo?.targetId != null ? String(this.callInfo!.targetId) : ''))
          .fontSize(14)
          .fontColor($r('app.color.badge_text'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
        Text(this.callInfo?.mode === 'video' ? $r('app.string.video_call_title') : $r('app.string.voice_call_title'))
          .fontSize(11)
          .fontColor($r('app.color.badge_text'));
      }
      .layoutWeight(1);

      Button($r('app.string.hangup'))
        .fontSize(12)
        .height(28)
        .margin({ left: 8 })
        .onClick(() => {
          void RtcCallManager.hangup();
          hideCallFloatWindow();
        });
    }
    .width('100%')
    .height('100%')
    .padding({ left: 12, right: 12 })
    .backgroundColor($r('app.color.tab_unselected'))
    .onTouch((e: TouchEvent) => {
      if (e.touches == null || e.touches.length === 0) {
        return;
      }
      const x = e.touches[0].x;
      const y = e.touches[0].y;
      if (e.type === TouchType.Down) {
        this.dragDistance = 0;
        this.dragging = false;
        this.lastX = x;
        this.lastY = y;
        return;
      }
      if (e.type === TouchType.Move) {
        const dx = x - this.lastX;
        const dy = y - this.lastY;
        this.lastX = x;
        this.lastY = y;
        this.dragDistance += Math.abs(dx) + Math.abs(dy);
        if (this.dragDistance > 10) {
          this.dragging = true;
        }
        if (this.dragging) {
          void moveCallFloatWindowBy(dx, dy);
        }
        return;
      }
      if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
        if (this.dragging) {
          void snapCallFloatWindowToEdge();
          this.dragging = false;
          return;
        }
        
        GlobalStateManager.emitRtcFloatExpand();
        hideCallFloatWindow();
      }
    });
  }
}

