
import { getFriendListApi, type FriendResponse } from '../../feature/friend/data/api/FriendApi';
import { inviteMembersApi } from '../../feature/group/data/api/GroupApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct GroupInvitePage {
  @State groupId: number = 0;
  @State friends: FriendResponse[] = [];
  @State selectedIds: number[] = [];
  @State loading: boolean = true;
  @State inviting: boolean = false;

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
    void this.loadFriends();
  }

  private async loadFriends(): Promise<void> {
    this.loading = true;
    try {
      const res = await getFriendListApi();
      if (isApiSuccess(res) && res.data) {
        this.friends = res.data;
      } else {
        this.friends = [];
      }
    } catch {
      this.friends = [];
    }
    this.loading = false;
  }

  private isSelected(id: number): boolean {
    return this.selectedIds.indexOf(id) >= 0;
  }

  private toggle(id: number): void {
    const next: number[] = [];
    let found = false;
    for (let i = 0; i < this.selectedIds.length; i++) {
      if (this.selectedIds[i] === id) {
        found = true;
      } else {
        next.push(this.selectedIds[i]);
      }
    }
    if (!found) {
      next.push(id);
    }
    this.selectedIds = next;
  }

  private displayName(f: FriendResponse): string {
    return (f.remarkNickName != null && f.remarkNickName.length > 0) ? f.remarkNickName : f.nickName;
  }

  private async onInvite(): Promise<void> {
    if (this.groupId <= 0 || this.inviting || this.selectedIds.length === 0) {
      return;
    }
    this.inviting = true;
    try {
      const res = await inviteMembersApi(this.groupId, this.selectedIds.slice());
      if (isApiSuccess(res)) {
        this.getUIContext().getRouter().back();
      } else {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.group_invite_failed') });
        } catch {
        }
      }
    } catch {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.group_invite_failed') });
      } catch {
      }
    }
    this.inviting = false;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.group_invite'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading')).padding(16);
      } else {
        List() {
          ForEach(this.friends, (f: FriendResponse) => {
            ListItem() {
              Row() {
                AvatarImage({ url: f.headImage, name: this.displayName(f), avatarSize: BoxImDimens.Avatar.sm })
                  .margin({ right: BoxImDimens.Spacing.sm });
                Text(this.displayName(f))
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1);
                if (this.isSelected(f.id)) {
                  Text($r('app.string.confirm'))
                    .fontSize(12)
                    .fontColor($r('app.color.tab_selected'));
                }
              }
              .width('100%')
              .padding(12)
              .onClick(() => {
                this.toggle(f.id);
              });
            }
          }, (f: FriendResponse) => String(f.id));
        }
        .layoutWeight(1)
        .width('100%');

        if (this.selectedIds.length > 0) {
          Button($r('app.string.send'))
            .width('90%')
            .margin(12)
            .onClick(() => {
              void this.onInvite();
            });
        }
      }
    }
    .width('100%')
    .height('100%');
  }
}
