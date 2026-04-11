
import { TeenagerModePreferences } from '../../core/common/preferences/TeenagerModePreferences';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Entry
@Component
struct TeenagerModePage {
  
  @State step: number = 1;
  @State isEnabled: boolean = false;
  @State password: string = '';
  @State confirmPassword: string = '';
  @State verifyPassword: string = '';
  @State savedPassword: string = '';
  @State errorMessage: string = '';
  @State showCloseDialog: boolean = false;
  private resManager: IResourceManager | null = null;
  private readonly pwdSlots: number[] = [0, 1, 2, 3];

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
    void this.loadState();
  }

  private async loadState(): Promise<void> {
    const en = await TeenagerModePreferences.isEnabled();
    const pwd = await TeenagerModePreferences.getSavedPassword();
    this.isEnabled = en;
    this.savedPassword = pwd;
    this.step = 1;
    this.password = '';
    this.confirmPassword = '';
    this.verifyPassword = '';
    this.errorMessage = '';
  }

  private filterDigits4(v: string): string {
    let s = '';
    for (let i = 0; i < v.length; i++) {
      const c = v.charAt(i);
      if (c >= '0' && c <= '9') {
        s += c;
      }
      if (s.length >= 4) {
        break;
      }
    }
    return s;
  }

  private scheduleStep2To3(): void {
    setTimeout((): void => {
      if (this.step === 2 && this.password.length === 4) {
        this.step = 3;
        this.confirmPassword = '';
        this.errorMessage = '';
      }
    }, 300);
  }

  private onConfirmPasswordComplete(): void {
    if (this.password === this.confirmPassword) {
      void TeenagerModePreferences.setEnabledWithPassword(this.password).then((): void => {
        this.isEnabled = true;
        this.savedPassword = this.password;
        this.step = 1;
        this.password = '';
        this.confirmPassword = '';
        this.errorMessage = '';
      });
    } else {
      this.errorMessage = this.getStr($r('app.string.teenager_password_mismatch'));
      this.confirmPassword = '';
    }
  }

  private onVerifyComplete(): void {
    if (this.verifyPassword === this.savedPassword) {
      void TeenagerModePreferences.disableAndClearPassword().then((): void => {
        this.isEnabled = false;
        this.savedPassword = '';
        this.step = 1;
        this.verifyPassword = '';
        this.errorMessage = '';
      });
    } else {
      this.errorMessage = this.getStr($r('app.string.teenager_password_wrong'));
      this.verifyPassword = '';
    }
  }

  @Builder
  PasswordDots(currentLen: number) {
    Row({ space: BoxImDimens.Spacing.md }) {
      ForEach(this.pwdSlots, (idx: number) => {
        Column() {
          if (currentLen > idx) {
            Text('●')
              .fontSize(22)
              .fontColor($r('app.color.text_primary'));
          }
        }
        .width(50)
        .height(50)
        .borderRadius(BoxImDimens.Radius.md)
        .backgroundColor($r('app.color.background_white'))
        .border({
          width: 1,
          color: idx === currentLen ? $r('app.color.tab_selected') : Color.Transparent
        })
        .justifyContent(FlexAlign.Center);
      }, (idx: number) => String(idx));
    }
  }

  build() {
    Stack() {
      Column() {
        SubPageNavBar({
          titleRes: $r('app.string.settings_teen_mode'),
          onBack: () => {
            this.getUIContext().getRouter().back();
          }
        });

        Column() {
          if (this.step === 1) {
            if (!this.isEnabled) {
              this.MainNotEnabled();
            } else {
              this.MainEnabled();
            }
          } else if (this.step === 2) {
            this.StepSetPassword();
          } else if (this.step === 3) {
            this.StepConfirmPassword();
          } else {
            this.StepVerifyPassword();
          }
        }
        .width('100%')
        .layoutWeight(1)
        .backgroundColor($r('app.color.background_default'));
      }
      .width('100%')
      .height('100%');

      if (this.showCloseDialog) {
        Column() {
          Column() {
            Text($r('app.string.teenager_close_title'))
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .margin({ bottom: 12 });
            Text($r('app.string.teenager_close_confirm'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .margin({ bottom: 20 });
            Row() {
              Button($r('app.string.cancel'))
                .layoutWeight(1)
                .margin({ right: 8 })
                .onClick(() => {
                  this.showCloseDialog = false;
                });
              Button($r('app.string.confirm'))
                .layoutWeight(1)
                .fontColor($r('app.color.badge_text'))
                .backgroundColor($r('app.color.tab_selected'))
                .onClick(() => {
                  this.showCloseDialog = false;
                  this.step = 4;
                  this.verifyPassword = '';
                  this.errorMessage = '';
                });
            }
            .width('100%');
          }
          .width('86%')
          .padding(20)
          .backgroundColor($r('app.color.start_window_background'))
          .borderRadius(12);
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.overlay_scrim'))
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
      }
    }
    .width('100%')
    .height('100%');
  }

  @Builder
  MainNotEnabled() {
    Column() {
      SymbolGlyph($r('sys.symbol.lock_fill'))
        .fontSize(80)
        .fontColor([$r('app.color.tab_selected')])
        .margin({ top: 60 });
      Text($r('app.string.settings_teen_mode'))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: BoxImDimens.Spacing.xl });
      Text($r('app.string.teenager_intro'))
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)
        .margin({ top: BoxImDimens.Spacing.lg, left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg });
      Button($r('app.string.teenager_open'))
        .width('100%')
        .height(50)
        .margin({ top: BoxImDimens.Spacing.xxl, left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg })
        .backgroundColor($r('app.color.tab_selected'))
        .onClick(() => {
          this.step = 2;
          this.password = '';
          this.errorMessage = '';
        });
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  MainEnabled() {
    Column() {
      SymbolGlyph($r('sys.symbol.checkmark_circle_fill'))
        .fontSize(80)
        .fontColor([$r('app.color.button_success')])
        .margin({ top: 60 });
      Text($r('app.string.teenager_enabled_title'))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: BoxImDimens.Spacing.xl });
      Text($r('app.string.teenager_enabled_tip'))
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: BoxImDimens.Spacing.lg });
      Button($r('app.string.teenager_close_btn'))
        .width('100%')
        .height(50)
        .margin({ top: BoxImDimens.Spacing.xxl, left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg })
        .fontColor($r('app.color.button_danger'))
        .backgroundColor($r('app.color.background_white'))
        .onClick(() => {
          this.showCloseDialog = true;
        });
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  StepSetPassword() {
    Column() {
      Text($r('app.string.teenager_set_password_label'))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 100 });
      Text($r('app.string.teenager_set_password_tip'))
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: BoxImDimens.Spacing.lg });
      Stack({ alignContent: Alignment.Center }) {
        this.PasswordDots(this.password.length);
        TextInput({ text: this.password })
          .width('100%')
          .constraintSize({ maxWidth: 280 })
          .height(56)
          .backgroundColor(Color.Transparent)
          .type(InputType.Number)
          .maxLength(4)
          .fontColor(Color.Transparent)
          .defaultFocus(true)
          .onChange((v: string) => {
            const f = this.filterDigits4(v);
            this.password = f;
            if (f.length === 4) {
              this.scheduleStep2To3();
            }
          });
      }
      .width('100%')
      .constraintSize({ maxWidth: 280 })
      .height(56)
      .margin({ top: BoxImDimens.Spacing.xxl });
    }
    .width('100%')
    .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg })
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  StepConfirmPassword() {
    Column() {
      Text($r('app.string.teenager_confirm_password_label'))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 100 });
      Text($r('app.string.teenager_set_password_tip'))
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: BoxImDimens.Spacing.lg });
      Stack({ alignContent: Alignment.Center }) {
        this.PasswordDots(this.confirmPassword.length);
        TextInput({ text: this.confirmPassword })
          .width('100%')
          .constraintSize({ maxWidth: 280 })
          .height(56)
          .backgroundColor(Color.Transparent)
          .type(InputType.Number)
          .maxLength(4)
          .fontColor(Color.Transparent)
          .defaultFocus(true)
          .onChange((v: string) => {
            const f = this.filterDigits4(v);
            this.confirmPassword = f;
            if (f.length === 4) {
              this.onConfirmPasswordComplete();
            }
          });
      }
      .width('100%')
      .constraintSize({ maxWidth: 280 })
      .height(56)
      .margin({ top: BoxImDimens.Spacing.xxl });
      if (this.errorMessage.length > 0) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor($r('app.color.button_danger'))
          .margin({ top: BoxImDimens.Spacing.md });
      }
    }
    .width('100%')
    .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg })
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  StepVerifyPassword() {
    Column() {
      Text($r('app.string.teenager_verify_password_label'))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 100 });
      Stack({ alignContent: Alignment.Center }) {
        this.PasswordDots(this.verifyPassword.length);
        TextInput({ text: this.verifyPassword })
          .width('100%')
          .constraintSize({ maxWidth: 280 })
          .height(56)
          .backgroundColor(Color.Transparent)
          .type(InputType.Number)
          .maxLength(4)
          .fontColor(Color.Transparent)
          .defaultFocus(true)
          .onChange((v: string) => {
            const f = this.filterDigits4(v);
            this.verifyPassword = f;
            if (f.length === 4) {
              this.onVerifyComplete();
            }
          });
      }
      .width('100%')
      .constraintSize({ maxWidth: 280 })
      .height(56)
      .margin({ top: BoxImDimens.Spacing.xxl });
      if (this.errorMessage.length > 0) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor($r('app.color.button_danger'))
          .margin({ top: BoxImDimens.Spacing.md });
      }
    }
    .width('100%')
    .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg })
    .alignItems(HorizontalAlign.Center);
  }
}
