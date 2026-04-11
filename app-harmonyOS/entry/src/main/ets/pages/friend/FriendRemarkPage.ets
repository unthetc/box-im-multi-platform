
import { updateFriendRemarkApi } from '../../feature/friend/data/api/FriendApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';

@Entry
@Component
struct FriendRemarkPage {
  @State friendId: number = 0;
  @State remark: string = '';
  @State loading: boolean = false;

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    const id = p['friendId'] as number | undefined;
    if (id != null && id > 0) {
      this.friendId = id;
    }
  }

  async save(): Promise<void> {
    if (this.friendId <= 0) return;
    this.loading = true;
    try {
      const res = await updateFriendRemarkApi(this.friendId, this.remark.trim());
      if (isApiSuccess(res)) {
        
        GlobalStateManager.notifyRefreshFriends();
        GlobalStateManager.notifyRefreshChats();
        GlobalStateManager.notifyRefreshUserInfo();
        this.getUIContext().getRouter().back();
      }
    } catch (_) {
    }
    this.loading = false;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.friend_remark_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });
      TextInput({ text: this.remark, placeholder: $r('app.string.friend_remark_optional') })
        .width('90%')
        .margin(16)
        .onChange((v: string) => {
          this.remark = v;
        });
      Button(this.loading ? $r('app.string.loading') : $r('app.string.save'))
        .width('80%')
        .enabled(!this.loading)
        .onClick(() => {
          void this.save();
        });
    }
    .width('100%')
    .height('100%');
  }
}
