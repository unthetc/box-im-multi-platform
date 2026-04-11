
import { searchUserApi } from '../../feature/friend/data/api/FriendApi';
import type { SearchUserResponse } from '../../feature/friend/data/api/FriendApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { Routes } from '../../core/navigation/Routes';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { friendRepository } from '../../feature/friend/data/repository/FriendRepositoryImpl';
import type { Friend } from '../../core/domain/model/Friend';

@Entry
@Component
struct AddFriendPage {
  @State keyword: string = '';
  @State results: SearchUserResponse[] = [];
  @State loading: boolean = false;
  @State errorText: string = '';
  @State applyDoneId: number = 0;
  @State friendIdsVersion: number = 0;
  private friendIdSet: Set<number> = new Set<number>();

  aboutToAppear(): void {
    
    void this.ensureFriendIdsLoaded();
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object> | undefined;
    if (p == null) {
      return;
    }
    const kw = p['keyword'] as string | undefined;
    if (kw != null && kw.length > 0) {
      this.keyword = kw;
      void this.doSearch();
    }
  }

  async doSearch(): Promise<void> {
    const q = this.keyword.trim();
    if (!q) {
      this.errorText = '';
      this.results = [];
      return;
    }
    this.loading = true;
    this.errorText = '';
    try {
      const res = await searchUserApi(q);
      if (isApiSuccess(res) && res.data) {
        const uid = TokenManager.getUserId();
        
        this.results = (res.data as SearchUserResponse[]).filter((u: SearchUserResponse) => (u?.id ?? 0) !== uid);
      } else {
        this.results = [];
        this.errorText = res.message ?? '';
      }
    } catch (e) {
      this.results = [];
      this.errorText = e instanceof Error ? e.message : '';
    }
    this.loading = false;
  }

  private async ensureFriendIdsLoaded(): Promise<void> {
    if (this.friendIdSet.size > 0) return;
    try {
      const list = await friendRepository.getFriendList();
      const next = new Set<number>();
      for (let i = 0; i < list.length; i++) {
        const f: Friend = list[i];
        if (f.deleted === true) continue;
        if (f.id > 0) next.add(f.id);
      }
      this.friendIdSet = next;
      this.friendIdsVersion++;
    } catch {
    }
  }

  private isFriendFlag(v: boolean | number | string | null | undefined): boolean {
    
    return v === true || v === 1 || v === '1' || v === 'true';
  }

  private isAlreadyFriend(u: SearchUserResponse): boolean {
    
    const _ = this.friendIdsVersion;
    return this.isFriendFlag(u.isFriend) || this.friendIdSet.has(u.id);
  }

  async doApply(target: SearchUserResponse): Promise<void> {
    if (this.isAlreadyFriend(target)) {
      this.errorText = '';
      return;
    }
    try {
      this.getUIContext().getRouter().pushUrl({
        url: Routes.FRIEND_APPLY,
        params: {
          friendId: target.id,
          titleName: (target.nickName ?? target.userName ?? '')
        }
      });
    } catch {
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.add_friend'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Row() {
        TextInput({ placeholder: $r('app.string.search_user_placeholder'), text: this.keyword })
          .layoutWeight(1)
          .height(40)
          .onChange((v: string) => {
            this.keyword = v;
          });
        Button($r('app.string.search'))
          .height(40)
          .margin({ left: 8 })
          .enabled(!this.loading)
          .onClick(() => {
            void this.doSearch();
          });
      }
      .width('100%')
      .padding(12);

      if (this.errorText.length > 0) {
        Text(this.errorText)
          .fontSize(14)
          .fontColor($r('app.color.error'))
          .margin(12);
      }

      if (this.loading) {
        Text($r('app.string.loading'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(16);
      } else {
        List({ space: 8 }) {
          ForEach(this.results, (u: SearchUserResponse) => {
            ListItem() {
              Row() {
                Column() {
                  Text(u.nickName ?? u.userName ?? '')
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'));
                  if (u.userName != null && u.userName.length > 0) {
                    Text('@' + u.userName)
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'));
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1);
                if (this.isAlreadyFriend(u)) {
                  Text($r('app.string.already_friend'))
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'));
                } else if (this.applyDoneId === u.id) {
                  Text($r('app.string.request_sent'))
                    .fontSize(14)
                    .fontColor($r('app.color.tab_selected'));
                } else {
                  Button($r('app.string.send_request'))
                    .height(32)
                    .onClick(() => {
                      void this.doApply(u);
                    });
                }
              }
              .width('100%')
              .padding(12);
            }
          }, (u: SearchUserResponse) => String(u.id));
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%');
  }
}
