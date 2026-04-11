
import { groupRepository } from '../../feature/group/data/repository/GroupRepositoryImpl';
import type { Group } from '../../core/domain/model/Group';
import type { Chat } from '../../core/domain/model/Chat';
import { ChatType } from '../../core/domain/model/Chat';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { RefreshController, RefreshLayout } from '@abner/refresh';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Component
export struct GroupListPage {
  @Prop showToolbar: boolean = true;
  @Prop showSearchPanel: boolean = false;
  @Prop searchQuery: string = '';
  @State groups: Group[] = [];
  @State loading: boolean = true;
  @State loadFailed: boolean = false;
  onOpenChat: (chat: Chat) => void = () => {};
  onOpenCreate: () => void = () => {};
  onOpenGroupInfo: (groupId: number) => void = () => {};
  private refreshCb: () => void = () => { this.loadGroups(); };
  private resManager: IResourceManager | null = null;
  private refreshController: RefreshController = new RefreshController();

  async loadGroups(): Promise<void> {
    this.loading = true;
    this.loadFailed = false;
    if (groupRepository.getGroupListResult) {
      const r = await groupRepository.getGroupListResult();
      this.groups = r.list;
      if (r.errorMessage != null && r.errorMessage.length > 0 && this.groups.length === 0) {
        this.loadFailed = true;
        try {
          this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
        } catch {
        }
      }
    } else {
      this.groups = await groupRepository.getGroupList();
    }
    
    
    const needFix = this.groups.filter((g: Group) => (g.memberCount ?? 0) <= 0);
    if (needFix.length > 0) {
      void Promise.all(needFix.map(async (g: Group) => {
        try {
          const members = await groupRepository.getGroupMembers(g.id);
          const cnt = members.filter(m => !m.quit).length;
          if (cnt > 0) {
            
            this.groups = this.groups.map((x: Group) => {
              if (x.id !== g.id) return x;
              
              const updated: Group = {
                id: x.id,
                name: x.name,
                headImage: x.headImage,
                headImageThumb: x.headImageThumb,
                ownerId: x.ownerId,
                notice: x.notice,
                remarkGroupName: x.remarkGroupName,
                isDnd: x.isDnd,
                isTop: x.isTop,
                isMuted: x.isMuted,
                isAllMuted: x.isAllMuted,
                isAllowInvite: x.isAllowInvite,
                isAllowShareCard: x.isAllowShareCard,
                quit: x.quit,
                dissolve: x.dissolve,
                isBanned: x.isBanned,
                reason: x.reason,
                memberCount: cnt
              };
              return updated;
            });
          }
        } catch {
        }
      }));
    }
    this.loading = false;
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) this.resManager = ctxObj.resourceManager;
    }
    this.loadGroups();
    GlobalStateManager.addRefreshGroupsListener(this.refreshCb);
  }

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  private getDisplayGroups(): Group[] {
    if (!this.showSearchPanel) {
      return this.groups;
    }
    const q = this.searchQuery.trim().toLowerCase();
    if (q.length === 0) {
      return this.groups;
    }
    const out: Group[] = [];
    for (let i = 0; i < this.groups.length; i++) {
      const g = this.groups[i];
      if (this.showName(g).toLowerCase().includes(q)) {
        out.push(g);
      }
    }
    return out;
  }

  aboutToDisappear(): void {
    GlobalStateManager.removeRefreshGroupsListener(this.refreshCb);
  }

  showName(g: Group): string {
    return (g.remarkGroupName && g.remarkGroupName.length > 0) ? g.remarkGroupName : g.name;
  }

  buildChatFromGroup(g: Group): Chat {
    const chat: Chat = {
      id: `group_${g.id}`,
      type: ChatType.GROUP,
      targetId: g.id,
      showName: this.showName(g),
      headImage: g.headImage,
      lastContent: null,
      lastSendTime: 0,
      unreadCount: 0,
      isDnd: false,
      isTop: false,
      atMe: false,
      atAll: false
    };
    return chat;
  }

  @Builder
  private GroupListContent() {
    Column() {
      if (this.showToolbar) {
        Row() {
          Button($r('app.string.create_group'))
            .fontSize(14)
            .onClick(() => {
              this.onOpenCreate();
            });
        }
        .width('100%')
        .height(44)
        .padding(8);
      }

      if (this.loading) {
        Text($r('app.string.loading'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(16);
      } else if (this.loadFailed && this.groups.length === 0) {
        Text($r('app.string.load_failed'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      } else if (this.groups.length === 0) {
        Text($r('app.string.group_empty'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      } else if (this.showSearchPanel && this.searchQuery.trim().length > 0 &&
        this.getDisplayGroups().length === 0) {
        Text(this.getStr($r('app.string.search_no_result')).replace('%s', this.searchQuery.trim()))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      } else {
        List() {
          ForEach(this.getDisplayGroups(), (g: Group) => {
            ListItem() {
              Row() {
                AvatarImage({
                  url: g.headImageThumb ?? g.headImage,
                  name: this.showName(g),
                  avatarSize: BoxImDimens.Avatar.sm,
                  placeholderType: 'group'
                })
                  .margin({ right: BoxImDimens.Spacing.sm });
                Column() {
                  Row() {
                    Text(this.showName(g))
                      .fontSize(16)
                      .fontColor($r('app.color.text_primary'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis });
                    Text(`${g.memberCount}${this.getStr($r('app.string.member_suffix'))}`)
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'))
                      .margin({ left: BoxImDimens.Spacing.sm });
                  }
                  .width('100%');
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                .onClick(() => { this.onOpenChat(this.buildChatFromGroup(g)); });
              }
              .width('100%')
              .padding(12);
            }
          });
        }
        .layoutWeight(1)
        .width('100%')
        .divider({
          strokeWidth: 0.5,
          color: $r('app.color.divider'),
          startMargin: 56,
          endMargin: 0
        });
      }
    }
    .width('100%')
    .height('100%');
  }

  build() {
    RefreshLayout({
      controller: this.refreshController,
      itemLayout: () => this.GroupListContent(),
      onRefresh: () => {
        void this.loadGroups().finally(() => {
          this.refreshController.finishRefresh();
        });
      },
      onLoadMore: () => {
        
        this.refreshController.finishLoadMore();
      }
    });
  }
}
