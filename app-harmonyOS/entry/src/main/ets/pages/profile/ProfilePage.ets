
import { TokenManager } from '../../core/common/manager/TokenManager';
import { authRepository } from '../../feature/auth/data/repository/AuthRepositoryImpl';
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import { Routes } from '../../core/navigation/Routes';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { SettingCell } from '../../core/ui/component/SettingCell';

interface IResourceManager {
  getStringSync(resId: number): string;
}

interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

interface IPromptResultWithIndex {
  index: number;
}

@Component
export struct ProfilePage {
  @State nickName: string = '';
  private resManager: IResourceManager | null = null;
  private readonly userInfoListener = (): void => {
    this.refreshNick();
  };

  private refreshNick(): void {
    const n = TokenManager.getNickName();
    const u = TokenManager.getUserName();
    this.nickName = n.length > 0 ? n : u;
  }

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const c = ctx as IContextWithResourceManager;
      if (c.resourceManager) {
        this.resManager = c.resourceManager;
      }
    }
    this.refreshNick();
    GlobalStateManager.addRefreshUserInfoListener(this.userInfoListener);
  }

  aboutToDisappear(): void {
    GlobalStateManager.removeRefreshUserInfoListener(this.userInfoListener);
  }

  private finishLogout(): void {
    authRepository.logout();
    AppStorage.setOrCreate('app_show_main', false);
  }

  private async promptClearHistoryAfterLogout(): Promise<void> {
    try {
      const r = await this.getUIContext().getPromptAction().showDialog({
        title: this.getStr($r('app.string.logout_clear_history_title')),
        message: this.getStr($r('app.string.logout_clear_history_message')),
        buttons: [
          { text: this.getStr($r('app.string.cancel')), color: $r('app.color.text_secondary') },
          { text: this.getStr($r('app.string.logout_keep_history')), color: $r('app.color.text_primary') },
          { text: this.getStr($r('app.string.logout_clear_history_and_exit')), color: $r('app.color.error') }
        ]
      });
      const dialogR = r as IPromptResultWithIndex;
      if (dialogR.index === 1) {
        this.finishLogout();
      } else if (dialogR.index === 2) {
        await chatRepository.clearAllLocalMessagesAndChats();
        this.finishLogout();
      }
    } catch (_e) {
    }
  }

  private async onLogoutPressed(): Promise<void> {
    try {
      const r = await this.getUIContext().getPromptAction().showDialog({
        title: this.getStr($r('app.string.logout_confirm_title')),
        message: this.getStr($r('app.string.logout_confirm_message')),
        buttons: [
          { text: this.getStr($r('app.string.cancel')), color: $r('app.color.text_secondary') },
          { text: this.getStr($r('app.string.exit_btn')), color: $r('app.color.error') }
        ]
      });
      const dialogR = r as IPromptResultWithIndex;
      if (dialogR.index === 1) {
        await this.promptClearHistoryAfterLogout();
      }
    } catch (_e) {
    }
  }

  @Builder
  MenuRow(title: Resource, onRowClick: () => void) {
    SettingCell({
      titleRes: title,
      insetDivider: false,
      onPressed: () => {
        onRowClick();
      }
    });
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          Row() {
            AvatarImage({
              url: TokenManager.getHeadImageThumb().length > 0 ? TokenManager.getHeadImageThumb() : null,
              avatarSize: BoxImDimens.Avatar.lg
            })
              .margin({ right: BoxImDimens.Spacing.md });
            Column() {
              Text(this.nickName.length > 0 ? this.nickName : TokenManager.getUserName())
                .fontSize(18)
                .fontColor($r('app.color.text_primary'))
                .fontWeight(FontWeight.Medium);
              Text('@' + TokenManager.getUserName())
                .fontSize(14)
                .fontColor($r('app.color.text_secondary'))
                .margin({ top: BoxImDimens.Spacing.xs });
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1);
            Button({ type: ButtonType.Circle, stateEffect: true }) {
              SymbolGlyph($r('sys.symbol.square_grid_2x2'))
                .fontSize(22)
                .fontColor([$r('app.color.tab_selected')]);
            }
            .width(40)
            .height(40)
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.USER_QRCODE });
            });
          }
          .width('100%')
          .padding(BoxImDimens.Spacing.lg)
          .backgroundColor($r('app.color.background_white'))
          .borderRadius(BoxImDimens.Radius.md)
          .margin({ left: BoxImDimens.Spacing.md, right: BoxImDimens.Spacing.md, top: 0 })
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: Routes.PROFILE_EDIT });
          });

          
          Column() {
            this.MenuRow($r('app.string.mine_profile'), (): void => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.PROFILE_EDIT });
            });
            Divider().color($r('app.color.divider')).strokeWidth(0.5);
            this.MenuRow($r('app.string.mine_security'), (): void => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.ACCOUNT_SECURITY });
            });
          }
          .width('100%')
          .margin({ top: BoxImDimens.Spacing.md });
          
          Column() {
            this.MenuRow($r('app.string.mine_settings'), (): void => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.SETTINGS_MAIN });
            });
            Divider().color($r('app.color.divider')).strokeWidth(0.5);
            this.MenuRow($r('app.string.mine_complaint'), (): void => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.COMPLAINT_PLACEHOLDER });
            });
            Divider().color($r('app.color.divider')).strokeWidth(0.5);
            this.MenuRow($r('app.string.mine_favorites'), (): void => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.FAVORITES_PLACEHOLDER });
            });
          }
          .width('100%')
          .margin({ top: BoxImDimens.Spacing.md });
          Column() {
            this.MenuRow($r('app.string.language_title'), (): void => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.LANGUAGE_SELECT });
            });
          }
          .width('100%')
          .margin({ top: BoxImDimens.Spacing.md });
          Column() {
            this.MenuRow($r('app.string.mine_about'), (): void => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.ABOUT_US });
            });
          }
          .width('100%')
          .margin({ top: BoxImDimens.Spacing.md });

          Button($r('app.string.logout'))
            .width('90%')
            .height(44)
            .margin({ top: BoxImDimens.Spacing.lg, bottom: BoxImDimens.Spacing.xl })
            .backgroundColor($r('app.color.button_danger'))
            .onClick(() => {
              void this.onLogoutPressed();
            });
        }
        .width('100%')
        .padding({ top: BoxImDimens.Spacing.sm, bottom: BoxImDimens.Spacing.xl });
      }
      .layoutWeight(1)
      .width('100%')
      .align(Alignment.TopStart);
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'));
  }
}
