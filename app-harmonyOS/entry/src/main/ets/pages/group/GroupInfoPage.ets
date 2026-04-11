
import { groupRepository } from '../../feature/group/data/repository/GroupRepositoryImpl';
import { Routes } from '../../core/navigation/Routes';
import type { Group, GroupMember } from '../../core/domain/model/Group';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { SettingCell } from '../../core/ui/component/SettingCell';
import { SettingSwitchCell } from '../../core/ui/component/SettingSwitchCell';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { setGroupTopApi, setGroupDndApi, getGroupMemberDisplayName } from '../../feature/group/data/api/GroupApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Component
export struct GroupInfoPage {
  groupId: number = 0;
  onBack: () => void = () => {};
  onOpenChat: (groupId: number, showName: string) => void = () => {};
  @State group: Group | null = null;
  @State members: GroupMember[] = [];
  @State loading: boolean = true;
  @State operating: boolean = false;
  @State isTop: boolean = false;
  @State isDnd: boolean = false;
  private resManager: IResourceManager | null = null;

  async load(): Promise<void> {
    this.loading = true;
    const g = await groupRepository.getGroupDetail(this.groupId);
    this.group = g;
    this.isTop = g?.isTop ?? false;
    this.isDnd = g?.isDnd ?? false;
    const m = await groupRepository.getGroupMembers(this.groupId);
    this.members = m;
    this.loading = false;
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) this.resManager = ctxObj.resourceManager;
    }
    this.load();
  }

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  private resolvedMemberCount(): number {
    if (this.group != null && this.group.memberCount > 0) return this.group.memberCount;
    return this.members.filter((m: GroupMember) => !m.quit).length;
  }

  private groupChatId(): string {
    return this.groupId > 0 ? `group_${this.groupId}` : '';
  }

  private myNickInGroup(): string {
    const uid = TokenManager.getUserId();
    if (uid <= 0) return '';
    const m = this.members.find((x: GroupMember) => x.userId === uid);
    if (!m) return '';
    return (m.remarkNickName && m.remarkNickName.length > 0) ? m.remarkNickName : m.nickName;
  }

  private previewMembers(): GroupMember[] {
    return this.members.filter((m: GroupMember) => !m.quit).slice(0, 8);
  }

  showMemberName(m: GroupMember): string {
    return getGroupMemberDisplayName(m);
  }

  get isOwner(): boolean {
    const g = this.group;
    if (!g) return false;
    const uid = TokenManager.getUserId();
    return uid > 0 && uid === g.ownerId;
  }

  get isManager(): boolean {
    const uid = TokenManager.getUserId();
    if (uid <= 0) return false;
    const m = this.members.find((x: GroupMember) => x.userId === uid);
    return m != null && (m.isManager === true);
  }

  get canManageGroupInfo(): boolean {
    return this.isOwner || this.isManager;
  }

  async onEditGroup(): Promise<void> {
    if (!this.group || this.operating) return;
    this.operating = true;
    await groupRepository.updateGroup(this.group);
    this.operating = false;
  }

  async onQuitGroup(): Promise<void> {
    if (!this.group || this.operating) return;
    try {
      const r = await this.getUIContext().getPromptAction().showDialog({
        title: $r('app.string.group_quit'),
        message: $r('app.string.group_quit_confirm_content'),
        buttons: [
          { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
          { text: $r('app.string.exit_btn'), color: $r('app.color.error') }
        ]
      });
      if (r.index !== 1) return;
      this.operating = true;
      await groupRepository.quitGroup(this.group.id);
      this.operating = false;
      this.onBack();
    } catch (_) {
      this.operating = false;
    }
  }

  async onDissolveGroup(): Promise<void> {
    if (!this.group || this.operating) return;
    try {
      const name = this.group.name ?? '';
      const msg = this.getStr($r('app.string.group_dismiss_confirm_content')).replace('%s', name);
      const r = await this.getUIContext().getPromptAction().showDialog({
        title: $r('app.string.group_dissolve'),
        message: msg,
        buttons: [
          { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
          { text: $r('app.string.dismiss_btn'), color: $r('app.color.error') }
        ]
      });
      if (r.index !== 1) return;
      this.operating = true;
      await groupRepository.dissolveGroup(this.group.id);
      this.operating = false;
      this.onBack();
    } catch (_) {
      this.operating = false;
    }
  }

  private async onTopChange(checked: boolean): Promise<void> {
    if (this.operating || this.groupId <= 0) return;
    
    this.operating = true;
    const prev = this.isTop;
    this.isTop = checked;
    try {
      const cid = this.groupChatId();
      if (cid.length > 0) {
        await chatRepository.setChatTop(cid, checked);
      } else {
        const res = await setGroupTopApi(this.groupId, checked);
        if (!isApiSuccess(res)) this.isTop = prev;
      }
    } catch {
      this.isTop = prev;
    }
    this.operating = false;
  }

  private async onDndChange(checked: boolean): Promise<void> {
    if (this.operating || this.groupId <= 0) return;
    this.operating = true;
    const prev = this.isDnd;
    this.isDnd = checked;
    try {
      const cid = this.groupChatId();
      if (cid.length > 0) {
        await chatRepository.setChatDnd(cid, checked);
      } else {
        const res = await setGroupDndApi(this.groupId, checked);
        if (!isApiSuccess(res)) this.isDnd = prev;
      }
    } catch {
      this.isDnd = prev;
    }
    this.operating = false;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.group_info'),
        onBack: () => {
          this.onBack();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .margin(24);
      } else if (this.group) {
        Scroll() {
          Column({ space: BoxImDimens.Spacing.md }) {
            
            Column() {
              Text($r('app.string.group_members'))
                .fontSize(BoxImDimens.TextSize.md)
                .fontColor($r('app.color.text_primary'))
                .padding({ left: BoxImDimens.Spacing.lg, top: BoxImDimens.Spacing.md, bottom: BoxImDimens.Spacing.sm });

              Grid() {
                
                GridItem() {
                  Column() {
                    Column() {
                      SymbolGlyph($r('sys.symbol.plus'))
                        .fontSize(22)
                        .fontColor([$r('app.color.text_secondary')]);
                    }
                    .width(BoxImDimens.Avatar.md)
                    .height(BoxImDimens.Avatar.md)
                    .borderRadius(BoxImDimens.Radius.md)
                    .backgroundColor($r('app.color.background_default'))
                    .justifyContent(FlexAlign.Center)
                    .alignItems(HorizontalAlign.Center);
                    Text($r('app.string.group_invite'))
                      .fontSize(10)
                      .fontColor($r('app.color.text_secondary'))
                      .maxLines(1)
                      .margin({ top: 4 });
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Center)
                  .onClick(() => {
                    if (this.group == null) {
                      return;
                    }
                    if (this.group.isAllowInvite) {
                      try {
                        this.getUIContext().getRouter().pushUrl({ url: Routes.GROUP_INVITE, params: { groupId: this.groupId } });
                      } catch {
                      }
                      return;
                    }
                    
                    if (this.canManageGroupInfo) {
                      void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.group_invite_not_allowed') });
                    }
                  });
                }

                ForEach(this.previewMembers(), (m: GroupMember) => {
                  GridItem() {
                    Column() {
                      AvatarImage({ url: m.headImage ?? null, name: this.showMemberName(m), avatarSize: BoxImDimens.Avatar.md });
                      Text(this.showMemberName(m))
                        .fontSize(10)
                        .fontColor($r('app.color.text_primary'))
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .margin({ top: 4 });
                    }
                    .width('100%')
                    .alignItems(HorizontalAlign.Center)
                    .onClick(() => {
                      this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(m.userId) } });
                    });
                  }
                }, (m: GroupMember) => String(m.userId));
              }
              .columnsTemplate('1fr 1fr 1fr 1fr 1fr')
              .rowsGap(BoxImDimens.Spacing.sm)
              .columnsGap(BoxImDimens.Spacing.sm)
              .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg, bottom: BoxImDimens.Spacing.md });

              Row() {
                Text(this.getStr($r('app.string.view_all_members')).replace('%d', String(this.resolvedMemberCount())))
                  .fontSize(12)
                  .fontColor($r('app.color.text_secondary'))
                  .layoutWeight(1)
                  .textAlign(TextAlign.Center);
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(14)
                  .fontColor([$r('app.color.text_tertiary')]);
              }
              .width('100%')
              .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg, bottom: BoxImDimens.Spacing.md })
              .onClick(() => {
                this.getUIContext().getRouter().pushUrl({
                  url: Routes.GROUP_MEMBERS,
                  params: { groupId: this.groupId, ownerId: this.group ? this.group.ownerId : 0 }
                });
              });
            }
            .width('100%')
            .backgroundColor($r('app.color.background_white'))
            .borderRadius(BoxImDimens.Radius.lg);

            
            Column() {
              SettingCell({
                titleRes: $r('app.string.group_name'),
                valueOverride: this.group!.name ?? '',
                showChevron: false,
                insetDivider: true,
                topRadius: BoxImDimens.Radius.lg
              });
              SettingCell({
                titleRes: $r('app.string.group_my_nick'),
                valueOverride: this.myNickInGroup(),
                showChevron: false,
                insetDivider: true
              });
              SettingCell({
                titleRes: $r('app.string.group_qrcode'),
                insetDivider: true,
                onPressed: () => {
                  const inv = this.group != null && this.group.isAllowInvite;
                  this.getUIContext().getRouter().pushUrl({
                    url: Routes.GROUP_QRCODE,
                    params: { groupId: this.groupId, isAllowInvite: inv ? '1' : '0' }
                  });
                }
              });
              SettingCell({
                titleRes: $r('app.string.edit_group_info'),
                insetDivider: true,
                bottomRadius: BoxImDimens.Radius.lg,
                onPressed: () => {
                  if (!this.canManageGroupInfo) {
                    void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_permission') });
                    return;
                  }
                  this.getUIContext().getRouter().pushUrl({ url: Routes.GROUP_EDIT, params: { groupId: this.groupId } });
                }
              });
            }
            .width('100%');

            if (this.isOwner) {
              
              SettingCell({
                titleRes: $r('app.string.group_manager'),
                insetDivider: true,
                topRadius: BoxImDimens.Radius.lg,
                bottomRadius: BoxImDimens.Radius.lg,
                onPressed: () => {
                  this.getUIContext().getRouter().pushUrl({ url: Routes.GROUP_MANAGER, params: { groupId: this.groupId } });
                }
              });
            }

            
            Column() {
              SettingSwitchCell({
                titleRes: $r('app.string.pin_chat'),
                checked: this.isTop,
                insetDivider: true,
                topRadius: BoxImDimens.Radius.lg,
                onCheckedChange: (checked: boolean) => { void this.onTopChange(checked); }
              });
              SettingSwitchCell({
                titleRes: $r('app.string.mute_chat'),
                checked: this.isDnd,
                insetDivider: true,
                bottomRadius: BoxImDimens.Radius.lg,
                onCheckedChange: (checked: boolean) => { void this.onDndChange(checked); }
              });
            }
            .width('100%');

            
            Column() {
              SettingCell({
                titleRes: $r('app.string.find_chat_history'),
                insetDivider: true,
                topRadius: BoxImDimens.Radius.lg,
                onPressed: () => {
                  const cid = this.groupChatId();
                  if (cid.length === 0) return;
                  this.getUIContext().getRouter().pushUrl({
                    url: Routes.CHAT_HISTORY,
                    params: { chatId: cid, backStepsToMain: '1' }
                  });
                }
              });
              SettingCell({
                titleRes: $r('app.string.clear_chat_history'),
                insetDivider: true,
                onPressed: async () => {
                  const cid = this.groupChatId();
                  if (cid.length === 0) return;
                  try {
                    const r = await this.getUIContext().getPromptAction().showDialog({
                      title: $r('app.string.clear_chat_history'),
                      message: $r('app.string.clear_chat_history_confirm'),
                      buttons: [
                        { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
                        { text: $r('app.string.confirm'), color: $r('app.color.error') }
                      ]
                    });
                    if (r.index !== 1) return;
                    await chatRepository.deleteAllMessages(cid);
                    GlobalStateManager.notifyRefreshChats();
                  } catch {
                  }
                }
              });
              SettingCell({
                titleRes: $r('app.string.complaint'),
                insetDivider: true,
                bottomRadius: BoxImDimens.Radius.lg,
                onPressed: () => {
                  this.getUIContext().getRouter().pushUrl({ url: Routes.COMPLAINT_PLACEHOLDER });
                }
              });
            }
            .width('100%');

            
            Button($r('app.string.enter_group_chat'))
              .height(BoxImDimens.Button.heightLg)
              .width('100%')
              .fontColor($r('app.color.badge_text'))
              .backgroundColor($r('app.color.tab_selected'))
              .borderRadius(BoxImDimens.Radius.md)
              .onClick(() => {
                this.onOpenChat(this.group!.id, this.group!.name);
              });

            Column() {
              if (!this.isOwner) {
                Button($r('app.string.group_quit'))
                  .height(BoxImDimens.Button.heightLg)
                  .width('100%')
                  .fontColor($r('app.color.error'))
                  .backgroundColor($r('app.color.background_white'))
                  .borderRadius(BoxImDimens.Radius.md)
                  .onClick(() => { void this.onQuitGroup(); });
              } else {
                Button($r('app.string.group_dissolve'))
                  .height(BoxImDimens.Button.heightLg)
                  .width('100%')
                  .fontColor($r('app.color.error'))
                  .backgroundColor($r('app.color.background_white'))
                  .borderRadius(BoxImDimens.Radius.md)
                  .onClick(() => { void this.onDissolveGroup(); });
              }
            }
            .width('100%');
          }
          .width('100%')
          .padding({
            left: BoxImDimens.Spacing.lg,
            right: BoxImDimens.Spacing.lg,
            top: BoxImDimens.Spacing.md,
            bottom: BoxImDimens.Spacing.xl
          });
        }
        .width('100%')
        .layoutWeight(1);
      } else {
        Text($r('app.string.load_failed'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .margin(24);
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'))
    .alignItems(HorizontalAlign.Center);
  }
}
