
import { TokenManager } from '../../core/common/manager/TokenManager';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { getGroupMembersApi, getGroupDetailApi, type GroupMemberResponse } from '../../feature/group/data/api/GroupApi';
import {
  getGroupCallInfoApi,
  rtcGroupJoinApi,
  type GroupCallUserInfoDto,
  type GroupSetupUserInfoBody
} from '../../feature/rtc/data/api/RtcApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import {
  RtcCallManager,
  type CallInfo,
  type GroupCallMember
} from '../../feature/rtc/domain/RtcCallManager';

@Entry
@Component
struct GroupCallPage {
  @State phase: 'pick' | 'call' = 'call';
  @State members: GroupMemberResponse[] = [];
  @State selectedIds: number[] = [];
  @State loading: boolean = true;
  @State callSnap: CallInfo | null = null;
  private groupId: number = 0;
  private groupName: string = '';
  private groupAvatar: string = '';
  private isHostFlow: boolean = false;
  private fromIncoming: boolean = false;
  private fromJoin: boolean = false;
  private modeStr: string = 'video';
  private presetUserInfosJson: string = '';

  private callListener: (c: CallInfo | null) => void = (c: CallInfo | null) => {
    this.callSnap = c;
  };

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, string | number>;
    const gid = this.parseNum(p['groupId']);
    this.groupId = gid;
    const gn = (p['groupName'] as string) ?? '';
    try {
      this.groupName = gn.length > 0 ? decodeURIComponent(gn) : '';
    } catch (_) {
      this.groupName = gn;
    }
    this.groupAvatar = (p['groupAvatar'] as string) ?? '';
    this.isHostFlow = p['isHost'] === '1' || p['isHost'] === 'true';
    this.fromIncoming = p['fromIncoming'] === '1' || p['fromIncoming'] === 'true';
    this.fromJoin = p['fromJoin'] === '1' || p['fromJoin'] === 'true';
    this.modeStr = (p['mode'] as string) ?? 'video';
    this.presetUserInfosJson = decodeURIComponent((p['userInfosJson'] as string) ?? '');
    RtcCallManager.addStateListener(this.callListener);
    void this.bootstrap();
  }

  aboutToDisappear(): void {
    RtcCallManager.removeStateListener(this.callListener);
  }

  private parseNum(v: string | number | undefined): number {
    if (typeof v === 'number' && v > 0) {
      return v;
    }
    if (typeof v === 'string') {
      const n = parseInt(v, 10);
      return !isNaN(n) ? n : 0;
    }
    return 0;
  }

  private async bootstrap(): Promise<void> {
    this.loading = true;
    if (this.groupId <= 0) {
      this.loading = false;
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
      } catch (_) {
      }
      this.getUIContext().getRouter().back();
      return;
    }
    if (this.fromIncoming) {
      const snap = GlobalStateManager.getIncomingGroupCallSnapshot();
      if (!snap || snap.groupId !== this.groupId) {
        this.loading = false;
        this.getUIContext().getRouter().back();
        return;
      }
      const detail = await getGroupDetailApi(this.groupId);
      if (isApiSuccess(detail) && detail.data) {
        const g = detail.data;
        this.groupName = g.remarkGroupName ?? g.name ?? this.groupName;
        this.groupAvatar = g.headImageThumb ?? g.headImage ?? '';
      }
      const initial = this.parseMemberJson(snap.memberInfosJson);
      const mode: 'voice' | 'video' = this.modeStr === 'voice' ? 'voice' : 'video';
      RtcCallManager.enterGroupCallAsCallee(
        snap.groupId,
        this.groupName,
        this.groupAvatar.length > 0 ? this.groupAvatar : null,
        snap.inviterId,
        snap.inviterName,
        snap.inviterAvatar ?? '',
        initial,
        mode
      );
      this.phase = 'call';
      this.loading = false;
      this.callSnap = RtcCallManager.getCurrentCall();
      return;
    }
    if (this.fromJoin) {
      const jr = await rtcGroupJoinApi(this.groupId);
      if (!isApiSuccess(jr)) {
        this.loading = false;
        try {
          await this.getUIContext().getPromptAction().showToast({ message: jr.message ?? '' });
        } catch (_) {
        }
        this.getUIContext().getRouter().back();
        return;
      }
      const info = await getGroupCallInfoApi(this.groupId);
      if (!isApiSuccess(info) || !info.data) {
        this.loading = false;
        this.getUIContext().getRouter().back();
        return;
      }
      const parts = this.mapDtoToMembers(info.data.userInfos);
      const mode: 'voice' | 'video' = this.modeStr === 'voice' ? 'voice' : 'video';
      RtcCallManager.bindOngoingGroupCall(this.groupId, this.groupName, this.groupAvatar.length > 0 ? this.groupAvatar : null,
        mode, parts);
      this.phase = 'call';
      this.loading = false;
      this.callSnap = RtcCallManager.getCurrentCall();
      return;
    }
    if (this.isHostFlow && this.presetUserInfosJson.length > 0) {
      const ok = await this.startHostWithJson();
      this.phase = 'call';
      this.loading = false;
      if (!ok) {
        this.getUIContext().getRouter().back();
      } else {
        this.callSnap = RtcCallManager.getCurrentCall();
      }
      return;
    }
    if (this.isHostFlow) {
      const gd = await getGroupDetailApi(this.groupId);
      if (isApiSuccess(gd) && gd.data) {
        this.groupName = gd.data.remarkGroupName ?? gd.data.name ?? this.groupName;
        this.groupAvatar = gd.data.headImageThumb ?? gd.data.headImage ?? '';
      }
      const res = await getGroupMembersApi(this.groupId);
      if (isApiSuccess(res) && res.data) {
        const uid = TokenManager.getUserId();
        this.members = res.data.filter(m => m.userId !== uid && m.quit !== true);
      }
      this.phase = 'pick';
      this.loading = false;
      return;
    }
    this.loading = false;
    this.getUIContext().getRouter().back();
  }

  private parseMemberJson(json: string | undefined): GroupCallMember[] {
    if (json == null || json.length === 0) {
      return [];
    }
    try {
      const arr = JSON.parse(json) as object[];
      if (!Array.isArray(arr)) {
        return [];
      }
      const out: GroupCallMember[] = [];
      for (let i = 0; i < arr.length; i++) {
        const o = arr[i] as Record<string, string | number | boolean>;
        const id = o['id'] as number;
        if (typeof id !== 'number') {
          continue;
        }
        const nick = (o['nickName'] as string) ?? (o['userName'] as string) ?? `用户${id}`;
        const head = (o['headImage'] as string) ?? '';
        const mic = o['isMicroPhone'] !== false;
        const cam = o['isCamera'] === true;
        const gm: GroupCallMember = { id: id, nickName: nick, headImage: head, isMuted: !mic, isCameraOn: cam };
        out.push(gm);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  private mapDtoToMembers(list: GroupCallUserInfoDto[] | null | undefined): GroupCallMember[] {
    if (list == null) {
      return [];
    }
    const out: GroupCallMember[] = [];
    for (let i = 0; i < list.length; i++) {
      const u = list[i];
      const gm: GroupCallMember = {
        id: u.id,
        nickName: u.nickName,
        headImage: u.headImage ?? '',
        isMuted: false,
        isCameraOn: false
      };
      out.push(gm);
    }
    return out;
  }

  private async startHostWithJson(): Promise<boolean> {
    const arr = JSON.parse(this.presetUserInfosJson) as object[];
    if (!Array.isArray(arr) || arr.length === 0) {
      return false;
    }
    const userInfos: GroupSetupUserInfoBody[] = [];
    for (let i = 0; i < arr.length; i++) {
      const o = arr[i] as Record<string, string | number | boolean>;
      const row: GroupSetupUserInfoBody = {
        id: o['id'] as number,
        nickName: (o['nickName'] as string) ?? '',
        headImage: (o['headImage'] as string) ?? '',
        isCamera: o['isCamera'] === true,
        isMicroPhone: o['isMicroPhone'] !== false,
        isShareScreen: false
      };
      userInfos.push(row);
    }
    const mode: 'voice' | 'video' = this.modeStr === 'voice' ? 'voice' : 'video';
    return await RtcCallManager.startGroupCallHttp(this.groupId, this.groupName,
      this.groupAvatar.length > 0 ? this.groupAvatar : null, userInfos, mode);
  }

  private toggleSelect(uid: number): void {
    const ix = this.selectedIds.indexOf(uid);
    if (ix >= 0) {
      this.selectedIds = this.selectedIds.filter(x => x !== uid);
    } else if (this.selectedIds.length < 8) {
      const next: number[] = [];
      for (let i = 0; i < this.selectedIds.length; i++) {
        next.push(this.selectedIds[i]);
      }
      next.push(uid);
      this.selectedIds = next;
    }
  }

  private async confirmPick(): Promise<void> {
    if (this.selectedIds.length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.group_call_select_at_least_one') });
      } catch (_) {
      }
      return;
    }
    const userInfos: GroupSetupUserInfoBody[] = [];
    for (let i = 0; i < this.selectedIds.length; i++) {
      const id = this.selectedIds[i];
      const m = this.members.find(x => x.userId === id);
      const row: GroupSetupUserInfoBody = {
        id: id,
        nickName: m ? this.memberName(m) : `用户${id}`,
        headImage: m?.headImage ?? '',
        isCamera: this.modeStr === 'video',
        isMicroPhone: true,
        isShareScreen: false
      };
      userInfos.push(row);
    }
    const mode: 'voice' | 'video' = this.modeStr === 'voice' ? 'voice' : 'video';
    const ok = await RtcCallManager.startGroupCallHttp(this.groupId, this.groupName,
      this.groupAvatar.length > 0 ? this.groupAvatar : null, userInfos, mode);
    if (ok) {
      this.phase = 'call';
      this.callSnap = RtcCallManager.getCurrentCall();
    } else {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.group_call_start_failed') });
      } catch (_) {
      }
    }
  }

  private memberName(m: GroupMemberResponse): string {
    if (m.remarkNickName != null && m.remarkNickName.length > 0) {
      return m.remarkNickName;
    }
    return m.nickName ?? '';
  }

  private durationText(c: CallInfo): string {
    const sec = Math.floor((Date.now() - c.startTime) / 1000);
    const m = Math.floor(sec / 60);
    const s = sec % 60;
    return (m < 10 ? '0' : '') + m + ':' + (s < 10 ? '0' : '') + s;
  }

  build() {
    Column() {
      if (this.phase === 'pick') {
        SubPageNavBar({ titleRes: $r('app.string.group_call_pick_members'), onBack: () => { this.getUIContext().getRouter().back(); } });
        if (this.loading) {
          Text($r('app.string.loading'))
            .margin(24);
        } else {
          List() {
            ForEach(this.members, (m: GroupMemberResponse) => {
              ListItem() {
                Row() {
                  AvatarImage({ url: m.headImage, avatarSize: 44 });
                  Text(this.memberName(m))
                    .layoutWeight(1)
                    .margin({ left: 12 })
                    .fontSize(16);
                  Text(this.selectedIds.indexOf(m.userId) >= 0 ? '✓' : '')
                    .fontSize(18)
                    .fontColor($r('app.color.tab_selected'));
                }
                .padding(12)
                .width('100%')
                .onClick(() => { this.toggleSelect(m.userId); });
              }
            }, (m: GroupMemberResponse) => String(m.userId));
          }
          .layoutWeight(1);
          Button($r('app.string.group_call_confirm_start'))
            .margin(16)
            .onClick(() => { void this.confirmPick(); });
        }
      } else {
        if (this.callSnap == null) {
          Text($r('app.string.loading'))
            .margin(24);
        } else {
          this.GroupCallActiveColumn();
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.group_call_screen_background'));
  }

  @Builder
  GroupCallActiveColumn() {
    if (this.callSnap == null) {
      Text($r('app.string.loading'));
    } else {
      Column() {
        Row() {
          Text(this.callSnap.targetName.length > 0 ? this.callSnap.targetName : $r('app.string.chat_group'))
            .fontSize(18)
            .fontColor($r('app.color.call_text_primary'))
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          if (this.callSnap.state === 'connected') {
            Text(this.durationText(this.callSnap))
              .fontSize(16)
              .fontColor($r('app.color.call_text_secondary'));
          }
        }
        .padding(16);
        if ((this.callSnap.members?.length ?? 0) > 0) {
          Grid() {
            ForEach(this.callSnap.members as GroupCallMember[], (m: GroupCallMember) => {
              GridItem() {
                Column() {
                  AvatarImage({ url: m.headImage, avatarSize: 56 });
                  Text(m.nickName)
                    .fontSize(12)
                    .fontColor($r('app.color.call_text_primary'))
                    .maxLines(1)
                    .margin({ top: 6 });
                }
                .padding(8);
              }
            }, (m: GroupCallMember) => String(m.id));
          }
          .columnsTemplate('1fr 1fr 1fr')
          .columnsGap(8)
          .rowsGap(8)
          .layoutWeight(1);
        } else {
          Blank().layoutWeight(1);
        }
        if (this.callSnap.state === 'ringing' && this.callSnap.isIncoming === true && this.callSnap.isHost !== true) {
          Row({ space: 32 }) {
            Button($r('app.string.reject'))
              .backgroundColor($r('app.color.button_danger'))
              .width(120)
              .onClick(() => {
                GlobalStateManager.clearIncomingGroupCallSnapshot();
                void RtcCallManager.hangup();
                this.getUIContext().getRouter().back();
              });
            Button($r('app.string.accept'))
              .backgroundColor($r('app.color.button_success'))
              .width(120)
              .onClick(() => {
                GlobalStateManager.clearIncomingGroupCallSnapshot();
                void RtcCallManager.accept();
              });
          }
          .justifyContent(FlexAlign.Center)
          .padding(24);
        } else if (this.callSnap.state === 'calling' && this.callSnap.isHost === true) {
          Button($r('app.string.cancel'))
            .backgroundColor($r('app.color.button_danger'))
            .margin(24)
            .onClick(() => {
              void RtcCallManager.hangup();
              this.getUIContext().getRouter().back();
            });
        } else if (this.callSnap.state === 'connected') {
          Row({ space: 24 }) {
            Button($r('app.string.call_toggle_mic'))
              .onClick(() => { RtcCallManager.toggleMic(); });
            if (this.callSnap.mode === 'video') {
              Button($r('app.string.call_toggle_camera'))
                .onClick(() => { RtcCallManager.toggleCamera(); });
            }
            Button($r('app.string.hangup'))
              .backgroundColor($r('app.color.button_danger'))
              .onClick(() => {
                void RtcCallManager.hangup();
                this.getUIContext().getRouter().back();
              });
          }
          .justifyContent(FlexAlign.Center)
          .padding(24);
        } else {
          Button($r('app.string.hangup'))
            .backgroundColor($r('app.color.button_danger'))
            .margin(24)
            .onClick(() => {
              void RtcCallManager.hangup();
              this.getUIContext().getRouter().back();
            });
        }
      }
      .width('100%')
      .height('100%');
    }
  }
}
