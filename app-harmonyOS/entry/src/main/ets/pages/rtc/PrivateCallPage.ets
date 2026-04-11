
import { CallPage } from '../../feature/rtc/presentation/CallPage';
import { RtcCallManager, createPrivateCallLegacyParams, type CallInfo } from '../../feature/rtc/domain/RtcCallManager';
import type common from '@ohos.app.ability.common';
import { showCallFloatWindow } from '../../feature/rtc/system/FloatCallWindowManager';

@Entry
@Component
struct PrivateCallPage {
  @State callSnap: CallInfo | null = null;
  @State durationTick: number = 0;
  private started: boolean = false;
  private timerId: number = -1;

  private targetId: number = 0;
  private targetName: string = '';
  private targetAvatar: string | null = null;
  private mode: 'voice' | 'video' = 'voice';
  private fromIncoming: boolean = false;

  private readonly callListener = (c: CallInfo | null): void => {
    this.callSnap = c;
    if (c != null && c.state === 'connected') {
      if (this.timerId < 0) {
        const id = setInterval(() => {
          this.durationTick++;
        }, 1000);
        this.timerId = typeof id === 'number' ? id : -1;
      }
    } else {
      if (this.timerId >= 0) {
        clearInterval(this.timerId);
        this.timerId = -1;
      }
      this.durationTick = 0;
      
      if (c == null || c.state === 'ended') {
        try {
          this.getUIContext().getRouter().back();
        } catch {
        }
      }
    }
  };

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, string | number | Object> | undefined;

    const rawIncoming = p != null ? p['fromIncoming'] : undefined;
    this.fromIncoming = rawIncoming === '1' || rawIncoming === 1 || rawIncoming === true;

    const rawId = p != null ? p['userId'] : undefined;
    if (typeof rawId === 'number') {
      this.targetId = rawId;
    } else if (typeof rawId === 'string') {
      const n = parseInt(rawId, 10);
      this.targetId = isNaN(n) ? 0 : n;
    }
    const rawName = p != null ? p['userName'] : undefined;
    this.targetName = typeof rawName === 'string' ? rawName : '';
    const rawAvatar = p != null ? p['avatar'] : undefined;
    this.targetAvatar = typeof rawAvatar === 'string' && rawAvatar.length > 0 ? rawAvatar : null;
    const rawMode = p != null ? p['mode'] : undefined;
    if (typeof rawMode === 'string' && (rawMode === 'video' || rawMode === 'voice')) {
      this.mode = rawMode;
    } else {
      this.mode = 'voice';
    }

    
    this.callSnap = RtcCallManager.getCurrentCall();
    RtcCallManager.addStateListener(this.callListener);
    RtcCallManager.setShowFloating(false);

    if (!this.started) {
      this.started = true;
      if (this.fromIncoming) {
        
      } else if (this.targetId > 0) {
        
        RtcCallManager.startCallLegacy(createPrivateCallLegacyParams(
          this.targetId,
          this.targetName.length > 0 ? this.targetName : String(this.targetId),
          this.targetAvatar,
          this.mode
        ));
      } else {
        try {
          void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
        } catch {
        }
        try {
          this.getUIContext().getRouter().back();
        } catch {
        }
      }
    }
  }

  aboutToDisappear(): void {
    RtcCallManager.removeStateListener(this.callListener);
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private onMinimize(): void {
    try {
      RtcCallManager.setShowFloating(true);
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext | null;
      if (ctx) {
        void showCallFloatWindow(ctx);
      }
      this.getUIContext().getRouter().back();
    } catch {
    }
  }

  build() {
    Column() {
      CallPage({
        callInfo: this.callSnap,
        durationTick: this.durationTick,
        isFloating: false,
        onAccept: () => { void RtcCallManager.accept(); },
        onHangup: () => {
          void RtcCallManager.hangup();
          try {
            this.getUIContext().getRouter().back();
          } catch {
          }
        },
        onMinimize: () => { this.onMinimize(); },
        onExpand: () => { RtcCallManager.setShowFloating(false); }
      })
        .width('100%')
        .height('100%');
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM]);
  }
}
