
import { friendRepository } from '../../feature/friend/data/repository/FriendRepositoryImpl';
import type { Friend } from '../../core/domain/model/Friend';
import type { Chat } from '../../core/domain/model/Chat';
import { ChatType } from '../../core/domain/model/Chat';
import { GlobalStateManager, type FriendOnlineStatusPayload } from '../../core/common/state/GlobalStateManager';
import { RefreshController, RefreshLayout } from '@abner/refresh';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { Routes } from '../../core/navigation/Routes';
import { firstLetterForIndex } from '../../core/common/util/PinyinUtils';

interface IResourceManager {
  getStringSync(resId: number): string;
}

interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Component
export struct FriendListPage {
  @Prop showToolbar: boolean = true;
  @Prop showSearchPanel: boolean = false;
  @Prop searchQuery: string = '';
  @State friends: Friend[] = [];
  @State loading: boolean = true;
  @State loadFailed: boolean = false;
  @State pendingBadge: number = 0;
  onOpenChat: (chat: Chat) => void = () => {};
  private refreshCb: () => void = () => {
    this.loadFriends();
    void GlobalStateManager.refreshFriendRequestBadgeFromServer();
    this.syncPendingBadge();
  };
  private refreshController: RefreshController = new RefreshController();
  private resManager: IResourceManager | null = null;
  private readonly onBadgeCb: () => void = (): void => {
    this.syncPendingBadge();
  };
  private readonly onFriendOnlineCb: (p: FriendOnlineStatusPayload) => void = (p: FriendOnlineStatusPayload): void => {
    if (p.userId <= 0) return;
    const next: Friend[] = [];
    let changed = false;
    for (let i = 0; i < this.friends.length; i++) {
      const f = this.friends[i];
      if (f.id === p.userId && f.online !== p.online) {
        next.push({
          id: f.id,
          nickName: f.nickName,
          headImage: f.headImage,
          remarkNickName: f.remarkNickName,
          online: p.online,
          isDnd: f.isDnd,
          isTop: f.isTop,
          companyName: f.companyName ?? null
        });
        changed = true;
      } else {
        next.push(f);
      }
    }
    if (changed) {
      this.friends = next;
    }
  };
  @State showIndexBar: boolean = true;
  @State currentIndexHint: string = '';
  private indexHintTimerId: number = -1;

  async loadFriends(): Promise<void> {
    const prompt = this.getUIContext().getPromptAction();
    this.loading = true;
    this.loadFailed = false;
    if (friendRepository.getFriendListResult) {
      const r = await friendRepository.getFriendListResult();
      this.friends = r.list;
      if (r.errorMessage != null && r.errorMessage.length > 0 && this.friends.length === 0) {
        this.loadFailed = true;
        try {
          prompt.showToast({ message: $r('app.string.load_failed') });
        } catch {
        }
      }
    } else {
      this.friends = await friendRepository.getFriendList();
    }
    this.loading = false;
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) {
        this.resManager = ctxObj.resourceManager;
      }
    }
    this.loadFriends();
    GlobalStateManager.addRefreshFriendsListener(this.refreshCb);
    GlobalStateManager.addFriendRequestBadgeListener(this.onBadgeCb);
    GlobalStateManager.addFriendOnlineStatusListener(this.onFriendOnlineCb);
    this.syncPendingBadge();
  }

  private syncPendingBadge(): void {
    this.pendingBadge = GlobalStateManager.getFriendRequestBadgeCount();
  }

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  aboutToDisappear(): void {
    GlobalStateManager.removeRefreshFriendsListener(this.refreshCb);
    GlobalStateManager.removeFriendRequestBadgeListener(this.onBadgeCb);
    GlobalStateManager.removeFriendOnlineStatusListener(this.onFriendOnlineCb);
  }

  showName(f: Friend): string {
    return (f.remarkNickName && f.remarkNickName.length > 0) ? f.remarkNickName : f.nickName;
  }

  buildChatFromFriend(f: Friend): Chat {
    const chat: Chat = {
      id: `private_${f.id}`,
      type: ChatType.PRIVATE,
      targetId: f.id,
      showName: this.showName(f),
      headImage: f.headImage,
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

  private getDisplayFriends(): Friend[] {
    if (!this.showSearchPanel) {
      return this.friends.filter((f: Friend) => f.deleted !== true);
    }
    const q = this.searchQuery.trim().toLowerCase();
    if (q.length === 0) {
      return this.friends.filter((f: Friend) => f.deleted !== true);
    }
    const out: Friend[] = [];
    for (let i = 0; i < this.friends.length; i++) {
      const f = this.friends[i];
      if (f.deleted === true) continue;
      if (this.showName(f).toLowerCase().includes(q)) {
        out.push(f);
      }
    }
    return out;
  }

  private sortedFriendsForIndex(): Friend[] {
    const list = this.getDisplayFriends().slice();
    list.sort((a: Friend, b: Friend) => {
      const an = this.showName(a);
      const bn = this.showName(b);
      const ak = firstLetterForIndex(an);
      const bk = firstLetterForIndex(bn);
      if (ak !== bk) {
        if (ak === '#') return 1;
        if (bk === '#') return -1;
        return ak < bk ? -1 : 1;
      }
      return an < bn ? -1 : (an > bn ? 1 : (a.id - b.id));
    });
    return list;
  }

  private indexLetters(): string[] {
    const letters: string[] = [];
    const list = this.sortedFriendsForIndex();
    for (let i = 0; i < list.length; i++) {
      const k = firstLetterForIndex(this.showName(list[i]));
      if (letters.length === 0 || letters[letters.length - 1] !== k) {
        letters.push(k);
      }
    }
    
    const idx = letters.indexOf('#');
    if (idx >= 0 && idx !== letters.length - 1) {
      letters.splice(idx, 1);
      letters.push('#');
    }
    return letters;
  }

  private showIndexHint(letter: string): void {
    this.currentIndexHint = letter;
    if (this.indexHintTimerId >= 0) {
      clearTimeout(this.indexHintTimerId);
    }
    const tid = setTimeout(() => {
      this.currentIndexHint = '';
      this.indexHintTimerId = -1;
    }, 600);
    this.indexHintTimerId = typeof tid === 'number' ? tid : -1;
  }

  @Builder
  private NewFriendEntryRow() {
    Row() {
      SymbolGlyph($r('sys.symbol.person_2'))
        .fontSize(28)
        .fontColor([$r('app.color.tab_selected')])
        .margin({ right: BoxImDimens.Spacing.md });
      Text($r('app.string.friend_new'))
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1);
      if (this.pendingBadge > 0) {
        if (this.pendingBadge > 99) {
          Text($r('app.string.badge_overflow'))
            .fontSize(9)
            .fontColor($r('app.color.badge_text'))
            .backgroundColor($r('app.color.badge_background'))
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .borderRadius(8)
            .margin({ right: 4 });
        } else {
          Text(String(this.pendingBadge))
            .fontSize(9)
            .fontColor($r('app.color.badge_text'))
            .backgroundColor($r('app.color.badge_background'))
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .borderRadius(8)
            .margin({ right: 4 });
        }
      }
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(14)
        .fontColor([$r('app.color.text_tertiary')]);
    }
    .width('100%')
    .padding({
      left: BoxImDimens.Spacing.md,
      right: BoxImDimens.Spacing.md,
      top: 12,
      bottom: 12
    })
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: Routes.FRIEND_REQUEST_LIST });
    });
  }

  @Builder
  private FriendListContent() {
    Column() {
      if (this.showToolbar) {
        Row() {
          Text($r('app.string.tab_friend'))
            .fontSize(18)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 12, right: 8, top: 8, bottom: 4 });
      }

      if (this.showSearchPanel && this.searchQuery.trim().length > 0 && this.getDisplayFriends().length === 0) {
        Text(this.getStr($r('app.string.search_no_result')).replace('%s', this.searchQuery.trim()))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      } else if (!this.loading && this.loadFailed && this.friends.length === 0) {
        Text($r('app.string.load_failed'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      } else if (this.loading) {
        Text($r('app.string.loading'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(16);
      } else {
        Stack({ alignContent: Alignment.TopEnd }) {
          List() {
          if (!this.showSearchPanel || this.searchQuery.trim().length === 0) {
            ListItem() {
              this.NewFriendEntryRow();
            }
          }
          ForEach(this.sortedFriendsForIndex(), (f: Friend) => {
            ListItem() {
              Row() {
                AvatarImage({ url: f.headImage, name: this.showName(f), avatarSize: BoxImDimens.Avatar.sm })
                  .margin({ right: BoxImDimens.Spacing.sm });
                Text(this.showName(f))
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1);
              }
              .width('100%')
              .padding(12)
              .onClick(() => {
                this.onOpenChat(this.buildChatFromFriend(f));
              })
              .gesture(
                LongPressGesture({ repeat: false, duration: 500 })
                  .onAction(() => {
                    this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: f.id } });
                  })
              );
            }
          }, (f: Friend) => String(f.id));
          }
          .layoutWeight(1)
          .width('100%')
          .divider({
            strokeWidth: 0.5,
            color: $r('app.color.divider'),
            startMargin: 56,
            endMargin: 0
          });

          if (this.showIndexBar && !this.showSearchPanel && this.indexLetters().length > 0) {
            Column({ space: 2 }) {
              ForEach(this.indexLetters(), (ch: string) => {
                Text(ch)
                  .fontSize(10)
                  .fontColor($r('app.color.text_secondary'))
                  .width(18)
                  .height(14)
                  .textAlign(TextAlign.Center)
                  .onClick(() => {
                    
                    this.showIndexHint(ch);
                  });
              }, (ch: string) => ch);
            }
            .padding({ top: 80, right: 6 })
            .backgroundColor(Color.Transparent);
          }

          if (this.currentIndexHint.length > 0) {
            Column() {
              Text(this.currentIndexHint)
                .fontSize(36)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.badge_text'));
            }
            .width(88)
            .height(88)
            .borderRadius(12)
            .backgroundColor($r('app.color.text_secondary'))
            .alignItems(HorizontalAlign.Center)
            .justifyContent(FlexAlign.Center)
            .position({ x: '50%', y: '40%' });
          }
        }
      }
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center);
  }

  build() {
    RefreshLayout({
      controller: this.refreshController,
      itemLayout: () => this.FriendListContent(),
      onRefresh: () => {
        void this.loadFriends().finally(() => {
          this.refreshController.finishRefresh();
          void GlobalStateManager.refreshFriendRequestBadgeFromServer();
          this.syncPendingBadge();
        });
      },
      onLoadMore: () => {
        this.refreshController.finishLoadMore();
      }
    });
  }
}
