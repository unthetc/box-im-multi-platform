
import {
  getGroupDetailApi,
  setGroupTopApi,
  setGroupDndApi,
  setGroupAllMutedApi,
  setGroupAllowInviteApi,
  setGroupAllowShareCardApi,
  type GroupResponse
} from '../../feature/group/data/api/GroupApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { SettingSwitchCell } from '../../core/ui/component/SettingSwitchCell';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { TokenManager } from '../../core/common/manager/TokenManager';

@Entry
@Component
struct GroupSettingPage {
  @State groupId: number = 0;
  @State isTop: boolean = false;
  @State isDnd: boolean = false;
  @State isAllMuted: boolean = false;
  @State isAllowInvite: boolean = true;
  @State isAllowShareCard: boolean = true;
  @State loading: boolean = true;
  @State operating: boolean = false;
  private snapshot: GroupResponse | null = null;
  private ownerId: number = 0;
  private isManager: boolean = false;

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, string | number>;
    const raw = p['groupId'];
    if (typeof raw === 'number' && raw > 0) {
      this.groupId = raw;
    } else if (typeof raw === 'string') {
      const n = parseInt(raw, 10);
      if (!isNaN(n) && n > 0) {
        this.groupId = n;
      }
    }
    void this.load();
  }

  async load(): Promise<void> {
    if (this.groupId <= 0) {
      this.loading = false;
      return;
    }
    this.loading = true;
    try {
      const res = await getGroupDetailApi(this.groupId);
      if (isApiSuccess(res) && res.data) {
        this.snapshot = res.data;
        this.isTop = res.data.isTop ?? false;
        this.isDnd = res.data.isDnd ?? false;
        this.isAllMuted = res.data.isAllMuted ?? false;
        this.isAllowInvite = res.data.isAllowInvite ?? true;
        this.isAllowShareCard = res.data.isAllowShareCard ?? true;
        this.ownerId = res.data.ownerId ?? 0;
        
        
        this.isManager = false;
      }
    } catch {
    }
    this.loading = false;
  }

  private canManageGroupSettings(): boolean {
    const me = TokenManager.getUserId();
    return me > 0 && (me === this.ownerId || this.isManager);
  }

  async onTopChange(v: boolean): Promise<void> {
    if (this.operating || this.groupId <= 0) {
      return;
    }
    this.operating = true;
    this.isTop = v;
    try {
      const res = await setGroupTopApi(this.groupId, v);
      if (!isApiSuccess(res)) {
        this.isTop = !v;
      }
    } catch {
      this.isTop = !v;
    }
    this.operating = false;
  }

  async onDndChange(v: boolean): Promise<void> {
    if (this.operating || this.groupId <= 0) {
      return;
    }
    this.operating = true;
    this.isDnd = v;
    try {
      const res = await setGroupDndApi(this.groupId, v);
      if (!isApiSuccess(res)) {
        this.isDnd = !v;
      }
    } catch {
      this.isDnd = !v;
    }
    this.operating = false;
  }

  async onAllMutedChange(v: boolean): Promise<void> {
    if (this.operating || this.groupId <= 0) return;
    if (!this.canManageGroupSettings()) {
      try {
        void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_permission') });
      } catch {
      }
      return;
    }
    this.operating = true;
    const prev = this.isAllMuted;
    this.isAllMuted = v;
    try {
      const res = await setGroupAllMutedApi(this.groupId, v);
      if (!isApiSuccess(res)) {
        this.isAllMuted = prev;
      }
    } catch {
      this.isAllMuted = prev;
    }
    this.operating = false;
  }

  async onAllowInviteChange(v: boolean): Promise<void> {
    if (this.operating || this.groupId <= 0) return;
    if (!this.canManageGroupSettings()) {
      try {
        void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_permission') });
      } catch {
      }
      return;
    }
    this.operating = true;
    const prev = this.isAllowInvite;
    this.isAllowInvite = v;
    try {
      const res = await setGroupAllowInviteApi(this.groupId, v);
      if (!isApiSuccess(res)) this.isAllowInvite = prev;
    } catch {
      this.isAllowInvite = prev;
    }
    this.operating = false;
  }

  async onAllowShareCardChange(v: boolean): Promise<void> {
    if (this.operating || this.groupId <= 0) return;
    if (!this.canManageGroupSettings()) {
      try {
        void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_permission') });
      } catch {
      }
      return;
    }
    this.operating = true;
    const prev = this.isAllowShareCard;
    this.isAllowShareCard = v;
    try {
      const res = await setGroupAllowShareCardApi(this.groupId, v);
      if (!isApiSuccess(res)) this.isAllowShareCard = prev;
    } catch {
      this.isAllowShareCard = prev;
    }
    this.operating = false;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.group_settings'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading')).padding(16);
      } else if (this.snapshot == null) {
        Text($r('app.string.load_failed')).padding(16).fontColor($r('app.color.text_tertiary'));
      } else {
        Column() {
          SettingSwitchCell({
            titleRes: $r('app.string.pin_chat'),
            checked: this.isTop,
            insetDivider: true,
            onCheckedChange: (checked: boolean) => { void this.onTopChange(checked); }
          });
          SettingSwitchCell({
            titleRes: $r('app.string.mute_chat'),
            checked: this.isDnd,
            insetDivider: true,
            onCheckedChange: (checked: boolean) => { void this.onDndChange(checked); }
          });
          SettingSwitchCell({
            titleRes: $r('app.string.group_all_muted'),
            checked: this.isAllMuted,
            insetDivider: true,
            onCheckedChange: (checked: boolean) => { void this.onAllMutedChange(checked); }
          });
          SettingSwitchCell({
            titleRes: $r('app.string.group_allow_invite'),
            checked: this.isAllowInvite,
            insetDivider: true,
            onCheckedChange: (checked: boolean) => { void this.onAllowInviteChange(checked); }
          });
          SettingSwitchCell({
            titleRes: $r('app.string.group_allow_share_card'),
            checked: this.isAllowShareCard,
            insetDivider: true,
            onCheckedChange: (checked: boolean) => { void this.onAllowShareCardChange(checked); }
          });
        }
        .width('100%');
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'))
    .padding({
      top: BoxImDimens.Spacing.md,
      left: BoxImDimens.Spacing.md,
      right: BoxImDimens.Spacing.md
    });
  }
}
