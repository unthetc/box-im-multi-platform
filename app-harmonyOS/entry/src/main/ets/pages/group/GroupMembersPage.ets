
import { getGroupMembersApi, getGroupDetailApi, getGroupMemberDisplayName } from '../../feature/group/data/api/GroupApi';
import type { GroupMemberResponse } from '../../feature/group/data/api/GroupApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { Routes } from '../../core/navigation/Routes';
import { setPendingAtUserIds } from '../chat/ChatAtPickPending';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { TokenManager } from '../../core/common/manager/TokenManager';

@Entry
@Component
struct GroupMembersPage {
  @State groupId: number = 0;
  @State ownerId: number = 0;
  @State members: GroupMemberResponse[] = [];
  @State loading: boolean = true;
  private pickAt: boolean = false;
  @State searchQuery: string = '';
  @State pickedUserIds: number[] = [];
  @State pickedAll: boolean = false;

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object | string>;
    const g = p['groupId'] as number | undefined;
    if (g != null && typeof g === 'number' && g > 0) {
      this.groupId = g;
    } else if (typeof p['groupId'] === 'string') {
      const gn = parseInt(p['groupId'] as string, 10);
      if (!isNaN(gn) && gn > 0) {
        this.groupId = gn;
      }
    }
    const pa = p['pickAt'] as string | undefined;
    this.pickAt = pa === '1' || pa === 'true';
    const owRaw = p['ownerId'] as number | string | undefined;
    if (typeof owRaw === 'number' && owRaw > 0) {
      this.ownerId = owRaw;
    } else if (typeof owRaw === 'string') {
      const on = parseInt(owRaw, 10);
      if (!isNaN(on) && on > 0) {
        this.ownerId = on;
      }
    }
    void this.load();
  }

  async load(): Promise<void> {
    if (this.groupId <= 0) {
      return;
    }
    this.loading = true;
    try {
      if (this.ownerId <= 0) {
        const gd = await getGroupDetailApi(this.groupId);
        if (isApiSuccess(gd) && gd.data) {
          this.ownerId = gd.data.ownerId ?? 0;
        }
      }
      const res = await getGroupMembersApi(this.groupId);
      if (isApiSuccess(res) && res.data) {
        this.members = res.data;
      } else {
        this.members = [];
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
        } catch (_) {
        }
      }
    } catch (_) {
      this.members = [];
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
      } catch (_e) {
      }
    }
    this.loading = false;
  }

  nameOf(m: GroupMemberResponse): string {
    return getGroupMemberDisplayName(m);
  }

  private getDisplayMembers(): GroupMemberResponse[] {
    const q = this.searchQuery.trim().toLowerCase();
    if (q.length === 0) return this.members;
    const out: GroupMemberResponse[] = [];
    for (let i = 0; i < this.members.length; i++) {
      const m = this.members[i];
      const nm = this.nameOf(m).trim().toLowerCase();
      if (nm.includes(q) || String(m.userId).includes(q)) {
        out.push(m);
      }
    }
    return out;
  }

  private removePickedUserId(uid: number): void {
    const next: number[] = [];
    for (let i = 0; i < this.pickedUserIds.length; i++) {
      const id = this.pickedUserIds[i];
      if (id !== uid) next.push(id);
    }
    this.pickedUserIds = next;
  }

  private pickedChipLabelForUid(uid: number): string {
    for (let i = 0; i < this.members.length; i++) {
      const m = this.members[i];
      if (m.userId === uid) {
        return this.nameOf(m);
      }
    }
    return String(uid);
  }

  @Builder
  private PickedChip(label: Resource | string, onRemove: () => void) {
    Row({ space: 6 }) {
      Text(label)
        .fontSize(12)
        .fontColor($r('app.color.tab_selected'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis });
      Button({ type: ButtonType.Circle, stateEffect: true }) {
        SymbolGlyph($r('sys.symbol.xmark'))
          .fontSize(12)
          .fontColor([$r('app.color.text_secondary')]);
      }
      .width(18)
      .height(18)
      .backgroundColor(Color.Transparent)
      .onClick(onRemove);
    }
    .padding({ left: 10, right: 8, top: 6, bottom: 6 })
    .backgroundColor($r('app.color.chat_screen_background'))
    .borderRadius(14);
  }

  private onMemberClick(m: GroupMemberResponse): void {
    if (this.pickAt) {
      if (m.userId <= 0) return;
      if (this.pickedAll) {
        this.pickedAll = false;
      }
      const next: number[] = [];
      let found = false;
      for (let i = 0; i < this.pickedUserIds.length; i++) {
        const id = this.pickedUserIds[i];
        if (id === m.userId) {
          found = true;
          continue;
        }
        next.push(id);
      }
      if (!found) next.push(m.userId);
      this.pickedUserIds = next;
      return;
    }
    try {
      this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(m.userId) } });
    } catch {
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: this.pickAt ? $r('app.string.chat_at_reply') : $r('app.string.group_members'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading')).padding(16);
      } else {
        Column() {
          if (this.pickAt) {
            TextInput({ placeholder: $r('app.string.search'), text: this.searchQuery })
              .width('100%')
              .height(40)
              .margin({ left: 12, right: 12, top: 8, bottom: 8 })
              .onChange((v: string) => {
                this.searchQuery = v;
              });

            if (this.pickedAll || this.pickedUserIds.length > 0) {
              Scroll() {
                Row({ space: 8 }) {
                  if (this.pickedAll) {
                    this.PickedChip($r('app.string.chat_at_all'), () => {
                      this.pickedAll = false;
                    });
                  } else {
                    ForEach(this.pickedUserIds, (uid: number) => {
                      this.PickedChip(this.pickedChipLabelForUid(uid), () => {
                        this.removePickedUserId(uid);
                      });
                    }, (uid: number) => String(uid));
                  }
                }
                .padding({ left: 12, right: 12, bottom: 8 });
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .width('100%');
            }
          }

          List() {
            if (this.pickAt && this.canAtAll()) {
              ListItem() {
                Row({ space: 12 }) {
                  Row() {
                    Text(this.pickedAll ? '✓' : '')
                      .fontSize(12)
                      .fontColor($r('app.color.badge_text'));
                  }
                  .width(20)
                  .height(20)
                  .justifyContent(FlexAlign.Center)
                  .alignItems(VerticalAlign.Center)
                  .backgroundColor(this.pickedAll ? $r('app.color.tab_selected') : $r('app.color.chat_screen_background'))
                  .borderRadius(10);
                  Text($r('app.string.chat_at_all'))
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1);
                }
                .width('100%')
                .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg, top: BoxImDimens.Spacing.md, bottom: BoxImDimens.Spacing.md })
                .onClick(() => {
                  this.pickedAll = !this.pickedAll;
                  if (this.pickedAll) {
                    this.pickedUserIds = [];
                  }
                });
              }
            }
            ForEach(this.getDisplayMembers(), (m: GroupMemberResponse) => {
              ListItem() {
                Row({ space: 12 }) {
                  if (this.pickAt) {
                    Row() {
                      Text(this.pickedUserIds.indexOf(m.userId) >= 0 ? '✓' : '')
                        .fontSize(12)
                        .fontColor($r('app.color.badge_text'));
                    }
                    .width(20)
                    .height(20)
                    .justifyContent(FlexAlign.Center)
                    .alignItems(VerticalAlign.Center)
                    .backgroundColor(this.pickedUserIds.indexOf(m.userId) >= 0 ? $r('app.color.tab_selected') : $r('app.color.chat_screen_background'))
                    .borderRadius(10);
                  }
                  AvatarImage({
                    url: m.headImage ?? null,
                    name: this.nameOf(m),
                    avatarSize: BoxImDimens.Avatar.md
                  })
                    .margin({ right: BoxImDimens.Spacing.sm });
                  Text(this.nameOf(m))
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1);
                  if (m.userId === this.ownerId) {
                    Text($r('app.string.group_owner'))
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'))
                      .margin({ right: 6 });
                  } else if (m.isManager === true) {
                    Text($r('app.string.group_member_manager_badge'))
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'));
                  }
                }
                .width('100%')
                .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg, top: BoxImDimens.Spacing.md, bottom: BoxImDimens.Spacing.md })
                .onClick(() => {
                  if (this.pickAt) {
                    this.pickedAll = false;
                  }
                  this.onMemberClick(m);
                });
              }
            }, (m: GroupMemberResponse) => String(m.userId));
          }
          .layoutWeight(1)
          .width('100%');

          if (this.pickAt) {
            Row({ space: 12 }) {
              Button($r('app.string.cancel'))
                .height(BoxImDimens.Button.heightLg)
                .backgroundColor($r('app.color.background_white'))
                .fontColor($r('app.color.tab_selected'))
                .borderRadius(BoxImDimens.Radius.md)
                .onClick(() => {
                  this.getUIContext().getRouter().back();
                });
              Button($r('app.string.confirm'))
                .layoutWeight(1)
                .height(BoxImDimens.Button.heightLg)
                .backgroundColor($r('app.color.tab_selected'))
                .fontColor($r('app.color.badge_text'))
                .borderRadius(BoxImDimens.Radius.md)
                .enabled(this.pickedAll || this.pickedUserIds.length > 0)
                .onClick(() => {
                  const out: number[] = [];
                  if (this.pickedAll) {
                    out.push(-1);
                  } else {
                    for (let i = 0; i < this.pickedUserIds.length; i++) out.push(this.pickedUserIds[i]);
                  }
                  setPendingAtUserIds(out);
                  this.getUIContext().getRouter().back();
                });
            }
            .width('100%')
            .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg, top: BoxImDimens.Spacing.md, bottom: BoxImDimens.Spacing.xl })
            .backgroundColor($r('app.color.background_default'));
          }
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%');
  }

  private canAtAll(): boolean {
    const uid = TokenManager.getUserId();
    if (uid <= 0) return false;
    if (this.ownerId > 0 && uid === this.ownerId) return true;
    const me = this.members.find((x: GroupMemberResponse) => x.userId === uid);
    return me != null && me.isManager === true;
  }
}
