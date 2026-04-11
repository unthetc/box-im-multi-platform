
import { authRepository } from '../data/repository/AuthRepositoryImpl';
import { Routes } from '../../../core/navigation/Routes';

@Component
export struct LoginPage {
  onLoginSuccess: () => void = () => {};
  @State userName: string = '';
  @State password: string = '';
  @State loading: boolean = false;
  @State errorMessage: string = '';

  async doLogin(): Promise<void> {
    if (!this.userName.trim() || !this.password.trim()) {
      this.errorMessage = String($r('app.string.error_login_empty'));
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    const result = await authRepository.login(this.userName.trim(), this.password);
    this.loading = false;
    if (result.success) {
      this.onLoginSuccess();
    } else {
      this.errorMessage = result.message ?? String($r('app.string.login_failed_generic'));
    }
  }

  build() {
    Column() {
      Text($r('app.string.login_title'))
        .fontSize(28)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 32 });
      TextInput({ placeholder: $r('app.string.login_username_hint'), text: this.userName })
        .onChange((v: string) => {
          this.userName = v;
        })
        .width('80%')
        .height(44)
        .margin({ bottom: 12 });
      TextInput({ placeholder: $r('app.string.login_password_hint'), text: this.password })
        .type(InputType.Password)
        .onChange((v: string) => {
          this.password = v;
        })
        .width('80%')
        .height(44)
        .margin({ bottom: 12 });
      Button($r('app.string.forgot_password'))
        .fontSize(14)
        .fontColor($r('app.color.tab_selected'))
        .backgroundColor(Color.Transparent)
        .margin({ bottom: 8 })
        .onClick(() => {
          this.getUIContext().getRouter().pushUrl({ url: Routes.RESET_PASSWORD, params: { mode: 'phone' } });
        });
      if (this.errorMessage.length > 0) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor($r('app.color.error'))
          .margin({ bottom: 8 });
      }
      Button(this.loading ? $r('app.string.please_wait') : $r('app.string.login_submit'))
        .enabled(!this.loading)
        .onClick(() => {
          void this.doLogin();
        })
        .width('80%')
        .height(44);
      Button($r('app.string.login_toggle_register'))
        .fontSize(14)
        .fontColor($r('app.color.tab_selected'))
        .backgroundColor(Color.Transparent)
        .margin({ top: 16 })
        .onClick(() => {
          this.getUIContext().getRouter().pushUrl({ url: Routes.REGISTER });
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }
}
