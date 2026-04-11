
import { applyFriendApi } from '../../feature/friend/data/api/FriendApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { TokenManager } from '../../core/common/manager/TokenManager';

interface IResourceManager {
  getStringSync(resId: number): string;
}

interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Entry
@Component
struct FriendApplyPage {
  @State friendId: number = 0;
  @State titleName: string = '';
  @State message: string = '';
  @State loading: boolean = false;
  @State errorText: string = '';
  private resManager: IResourceManager | null = null;

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) {
        this.resManager = ctxObj.resourceManager;
      }
    }
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object> | undefined;
    if (p == null) return;
    const idRaw = p['friendId'];
    const nRaw = p['titleName'];
    const idNum = typeof idRaw === 'number' ? idRaw : parseInt(String(idRaw ?? '0'), 10);
    this.friendId = isNaN(idNum) ? 0 : idNum;
    this.titleName = typeof nRaw === 'string' ? nRaw : String(nRaw ?? '');

    
    if (this.message.trim().length === 0) {
      const nick = TokenManager.getNickName().trim() || TokenManager.getUserName().trim();
      const tpl = this.resManager != null ? this.resManager.getStringSync($r('app.string.friend_apply_default_msg').id) : '';
      const built = (tpl && tpl.length > 0) ? tpl.replace('%s', nick) : nick;
      this.message = built;
    }
  }

  async doApply(): Promise<void> {
    if (this.friendId <= 0 || this.loading) return;
    this.loading = true;
    this.errorText = '';
    try {
      const res = await applyFriendApi(this.friendId, this.message.trim() || null);
      if (isApiSuccess(res)) {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_sent') });
        this.getUIContext().getRouter().back();
      } else {
        this.errorText = res.message ?? '';
      }
    } catch (e) {
      this.errorText = e instanceof Error ? e.message : '';
    }
    this.loading = false;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.friend_apply_title'),
        onBack: () => this.getUIContext().getRouter().back()
      });

      if (this.titleName.length > 0) {
        Text(this.titleName)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .margin({ left: 12, right: 12, top: 12 });
      }

      TextInput({ placeholder: $r('app.string.friend_remark_optional'), text: this.message })
        .width('100%')
        .height(40)
        .margin({ left: 12, right: 12, top: 12 })
        .enabled(!this.loading)
        .onChange((v: string) => {
          this.message = v;
        });

      if (this.errorText.length > 0) {
        Text(this.errorText)
          .fontSize(14)
          .fontColor($r('app.color.error'))
          .margin(12);
      }

      Button(this.loading ? $r('app.string.loading') : $r('app.string.send_request'))
        .margin(12)
        .width('calc(100% - 24vp)')
        .height(40)
        .enabled(!this.loading && this.friendId > 0)
        .onClick(() => {
          void this.doApply();
        });
    }
    .width('100%')
    .height('100%');
  }
}

