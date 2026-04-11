
import { friendRepository } from '../../feature/friend/data/repository/FriendRepositoryImpl';
import type { FriendRequest } from '../../core/domain/model/Friend';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct FriendRequestListPage {
  @State requests: FriendRequest[] = [];
  @State loading: boolean = true;
  @State operatingId: number = -1;
  @State selectedTab: 'received' | 'sent' = 'received';

  async load(): Promise<void> {
    this.loading = true;
    this.requests = await friendRepository.getRequestList();
    this.loading = false;
  }

  aboutToAppear(): void {
    void this.load();
  }

  isReceived(req: FriendRequest): boolean {
    return req.receiverId === TokenManager.getUserId();
  }

  isPending(req: FriendRequest): boolean {
    
    return req.status === 1 || req.status === 0;
  }

  private filteredRequests(): FriendRequest[] {
    const uid = TokenManager.getUserId();
    const out: FriendRequest[] = [];
    for (let i = 0; i < this.requests.length; i++) {
      const r = this.requests[i];
      const isRecv = r.receiverId === uid;
      if (this.selectedTab === 'received') {
        if (isRecv) out.push(r);
      } else {
        if (!isRecv) out.push(r);
      }
    }
    return out;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.friend_request_list'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Row({ space: 8 }) {
        Button($r('app.string.tab_received'))
          .layoutWeight(1)
          .height(36)
          .backgroundColor(this.selectedTab === 'received' ? $r('app.color.tab_selected') : $r('app.color.background_default'))
          .fontColor(this.selectedTab === 'received' ? $r('app.color.background_white') : $r('app.color.text_secondary'))
          .onClick(() => {
            this.selectedTab = 'received';
          });
        Button($r('app.string.tab_sent'))
          .layoutWeight(1)
          .height(36)
          .backgroundColor(this.selectedTab === 'sent' ? $r('app.color.tab_selected') : $r('app.color.background_default'))
          .fontColor(this.selectedTab === 'sent' ? $r('app.color.background_white') : $r('app.color.text_secondary'))
          .onClick(() => {
            this.selectedTab = 'sent';
          });
      }
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .width('100%');

      if (this.loading) {
        Text($r('app.string.loading'))
          .padding(16);
      } else if (this.filteredRequests().length === 0) {
        Text($r('app.string.no_requests'))
          .padding(24);
      } else {
        List() {
          ForEach(this.filteredRequests(), (req: FriendRequest) => {
            ListItem() {
              Row({ space: 12 }) {
                Column() {
                  Text(req.senderNickName ?? '')
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis });
                  if (req.message != null && req.message.length > 0) {
                    Text(req.message)
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'))
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .margin({ top: 4 });
                  }
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start);

                if (this.isPending(req) && this.isReceived(req)) {
                  Row({ space: 8 }) {
                    Button($r('app.string.approve'))
                      .height(32)
                      .backgroundColor($r('app.color.button_success'))
                      .enabled(this.operatingId < 0)
                      .onClick(async () => {
                        this.operatingId = req.id;
                        await friendRepository.approveRequest(req.id);
                        this.operatingId = -1;
                        await this.load();
                        GlobalStateManager.notifyRefreshFriends();
                        GlobalStateManager.refreshFriendRequestBadgeFromServer();
                      });
                    Button($r('app.string.reject'))
                      .height(32)
                      .backgroundColor($r('app.color.button_danger'))
                      .enabled(this.operatingId < 0)
                      .onClick(async () => {
                        this.operatingId = req.id;
                        await friendRepository.rejectRequest(req.id);
                        this.operatingId = -1;
                        await this.load();
                        GlobalStateManager.refreshFriendRequestBadgeFromServer();
                      });
                  }
                } else if (this.isPending(req) && !this.isReceived(req)) {
                  Button($r('app.string.recall'))
                    .height(32)
                    .backgroundColor($r('app.color.button_danger'))
                    .enabled(this.operatingId < 0)
                    .onClick(async () => {
                      this.operatingId = req.id;
                      await friendRepository.recallRequest(req.id);
                      this.operatingId = -1;
                      await this.load();
                      GlobalStateManager.refreshFriendRequestBadgeFromServer();
                    });
                }
              }
              .width('100%')
              .padding(12);
            }
          }, (req: FriendRequest) => String(req.id));
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%');
  }
}
