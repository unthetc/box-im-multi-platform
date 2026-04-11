
import {
  getGroupDetailApi,
  getGroupMembersApi,
  addGroupManagersApi,
  removeGroupManagersApi,
  getGroupMemberDisplayName,
  type GroupMemberResponse
} from '../../feature/group/data/api/GroupApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { Routes } from '../../core/navigation/Routes';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface ICtxRm {
  resourceManager?: IResourceManager;
}

@Entry
@Component
struct GroupManagerPage {
  @State groupId: number = 0;
  @State ownerId: number = 0;
  @State members: GroupMemberResponse[] = [];
  @State loading: boolean = true;
  @State pickerOpen: boolean = false;
  @State pickIds: number[] = [];
  private resManager: IResourceManager | null = null;

  aboutToAppear(): void {
    const host = this.getUIContext().getHostContext() as ICtxRm | null;
    if (host != null && host.resourceManager != null) {
      this.resManager = host.resourceManager;
    }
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
    void this.reload();
  }

  private nameOf(m: GroupMemberResponse): string {
    return getGroupMemberDisplayName(m);
  }

  private async reload(): Promise<void> {
    if (this.groupId <= 0) {
      return;
    }
    this.loading = true;
    try {
      const gd = await getGroupDetailApi(this.groupId);
      if (isApiSuccess(gd) && gd.data) {
        this.ownerId = gd.data.ownerId ?? 0;
      }
      const res = await getGroupMembersApi(this.groupId);
      if (isApiSuccess(res) && res.data) {
        this.members = res.data;
      } else {
        this.members = [];
      }
    } catch {
      this.members = [];
    }
    this.loading = false;
  }

  private activeMembers(): GroupMemberResponse[] {
    const out: GroupMemberResponse[] = [];
    for (let i = 0; i < this.members.length; i++) {
      if (this.members[i].quit !== true) {
        out.push(this.members[i]);
      }
    }
    return out;
  }

  private managerMembers(): GroupMemberResponse[] {
    const o = this.ownerId;
    const list: GroupMemberResponse[] = [];
    const all = this.activeMembers();
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      if (m.isManager === true && m.userId !== o) {
        list.push(m);
      }
    }
    return list;
  }

  private selectableForManager(): GroupMemberResponse[] {
    const o = this.ownerId;
    const list: GroupMemberResponse[] = [];
    const all = this.activeMembers();
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      if (m.userId !== o && m.isManager !== true) {
        list.push(m);
      }
    }
    return list;
  }

  private ownerMember(): GroupMemberResponse | null {
    const o = this.ownerId;
    const all = this.activeMembers();
    for (let i = 0; i < all.length; i++) {
      if (all[i].userId === o) {
        return all[i];
      }
    }
    return null;
  }

  private isOwner(): boolean {
    const me = TokenManager.getUserId();
    return me > 0 && me === this.ownerId;
  }

  private togglePick(id: number): void {
    const next: number[] = [];
    let found = false;
    for (let i = 0; i < this.pickIds.length; i++) {
      if (this.pickIds[i] === id) {
        found = true;
      } else {
        next.push(this.pickIds[i]);
      }
    }
    if (!found) {
      next.push(id);
    }
    this.pickIds = next;
  }

  private isPicked(id: number): boolean {
    return this.pickIds.indexOf(id) >= 0;
  }

  private async confirmRemoveManager(userId: number): Promise<void> {
    
    
    const res = await removeGroupManagersApi(this.groupId, [userId]);
    if (isApiSuccess(res)) {
      await this.reload();
    } else {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
      } catch {
      }
    }
  }

  private async confirmAddManagers(): Promise<void> {
    if (this.pickIds.length === 0) {
      this.pickerOpen = false;
      return;
    }
    const res = await addGroupManagersApi(this.groupId, this.pickIds.slice());
    this.pickerOpen = false;
    this.pickIds = [];
    if (isApiSuccess(res)) {
      await this.reload();
    } else {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
      } catch {
      }
    }
  }

  build() {
    Stack() {
      Column() {
        SubPageNavBar({
          titleRes: $r('app.string.group_manager'),
          onBack: () => {
            this.getUIContext().getRouter().back();
          }
        });

        if (this.loading) {
          Text($r('app.string.loading')).padding(16);
        } else if (!this.isOwner()) {
          Text($r('app.string.group_manager_only_owner'))
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .padding(20);
        } else {
          List() {
            ListItem() {
              Text($r('app.string.group_owner'))
                .fontSize(13)
                .fontColor($r('app.color.text_tertiary'))
                .padding({ left: 12, top: 8, bottom: 4 });
            }
            ListItem() {
              Row() {
                Text(this.ownerMember() != null ? this.nameOf(this.ownerMember()!) : '')
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1);
              }
              .width('100%')
              .padding(12)
              .onClick(() => {
                const om = this.ownerMember();
                if (om != null && om.userId > 0) {
                  this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(om.userId) } });
                }
              });
            }
            ListItem() {
              Row() {
                Text($r('app.string.group_managers_section'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_tertiary'))
                  .layoutWeight(1);
                Button($r('app.string.group_add_managers'))
                  .fontSize(13)
                  .height(32)
                  .backgroundColor(Color.Transparent)
                  .fontColor($r('app.color.tab_selected'))
                  .onClick(() => {
                    const sel = this.selectableForManager();
                    if (sel.length === 0) {
                      void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.group_no_promotable_members') });
                      return;
                    }
                    this.pickIds = [];
                    this.pickerOpen = true;
                  });
              }
              .width('100%')
              .padding({ left: 12, right: 8, top: 12, bottom: 4 });
            }
            ForEach(this.managerMembers(), (m: GroupMemberResponse) => {
              ListItem() {
                Row() {
                  Text(this.nameOf(m))
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1);
                  Button($r('app.string.group_action_remove_manager'))
                    .fontSize(13)
                    .height(32)
                    .backgroundColor(Color.Transparent)
                    .fontColor($r('app.color.tab_selected'))
                    .onClick(() => {
                      void this.confirmRemoveManager(m.userId);
                    });
                }
                .width('100%')
                .padding(12)
                .onClick(() => {
                  this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(m.userId) } });
                });
              }
            }, (m: GroupMemberResponse) => `mgr_${m.userId}`);
          }
          .layoutWeight(1)
          .width('100%');
        }
      }
      .width('100%')
      .height('100%');

      if (this.pickerOpen) {
        Column() {
          Row() {
            Button($r('app.string.cancel'))
              .backgroundColor(Color.Transparent)
              .onClick(() => {
                this.pickerOpen = false;
                this.pickIds = [];
              });
            Text($r('app.string.group_add_managers'))
              .fontSize(16)
              .layoutWeight(1)
              .textAlign(TextAlign.Center);
            Button($r('app.string.group_confirm_add_managers'))
              .backgroundColor(Color.Transparent)
              .fontColor($r('app.color.tab_selected'))
              .onClick(() => {
                void this.confirmAddManagers();
              });
          }
          .width('100%')
          .height(44)
          .padding(8);
          List() {
            ForEach(this.selectableForManager(), (m: GroupMemberResponse) => {
              ListItem() {
                Row() {
                  Text(this.nameOf(m))
                    .fontSize(16)
                    .layoutWeight(1);
                  if (this.isPicked(m.userId)) {
                    Text($r('app.string.confirm'))
                      .fontSize(12)
                      .fontColor($r('app.color.tab_selected'));
                  }
                }
                .width('100%')
                .padding(12)
                .onClick(() => {
                  this.togglePick(m.userId);
                });
              }
            }, (m: GroupMemberResponse) => `pick_${m.userId}`);
          }
          .layoutWeight(1)
          .width('100%')
          .backgroundColor($r('app.color.chat_tools_panel_background'));
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.start_window_background'));
      }
    }
    .width('100%')
    .height('100%');
  }
}
