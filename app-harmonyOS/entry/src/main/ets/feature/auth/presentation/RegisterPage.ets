import { SubPageNavBar } from '../../../core/ui/component/SubPageNavBar';
import { authRepository } from '../data/repository/AuthRepositoryImpl';
import type { RegisterRequest } from '../data/model/RegisterRequest';

@Entry
@Component
struct RegisterPage {
  @State userName: string = '';
  @State password: string = '';
  @State nickName: string = '';
  @State loading: boolean = false;
  @State errorMessage: string = '';

  async doRegister(): Promise<void> {
    const un = this.userName.trim();
    const pw = this.password.trim();
    if (!un || !pw) {
      this.errorMessage = String($r('app.string.error_login_empty'));
      return;
    }
    if (un.length < 4 || un.length > 10) {
      this.errorMessage = String($r('app.string.username_rule_4_10'));
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    const req: RegisterRequest = { userName: un, password: pw, nickName: this.nickName.trim() || undefined };
    const result = await authRepository.register(req);
    this.loading = false;
    if (result.success) {
      this.getUIContext().getRouter().back();
    } else {
      this.errorMessage = result.message ?? String($r('app.string.register_failed_generic'));
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.register_screen_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      TextInput({ placeholder: $r('app.string.register_username_hint'), text: this.userName })
        .onChange((v: string) => { this.userName = v; })
        .width('80%')
        .height(44)
        .margin({ bottom: 12 });
      TextInput({ placeholder: $r('app.string.login_password_hint'), text: this.password })
        .type(InputType.Password)
        .onChange((v: string) => { this.password = v; })
        .width('80%')
        .height(44)
        .margin({ bottom: 12 });
      TextInput({ placeholder: $r('app.string.register_nickname_hint'), text: this.nickName })
        .onChange((v: string) => { this.nickName = v; })
        .width('80%')
        .height(44)
        .margin({ bottom: 16 });
      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor($r('app.color.error'))
          .margin({ bottom: 8 });
      }
      Button(this.loading ? $r('app.string.loading') : $r('app.string.register_submit'))
        .enabled(!this.loading)
        .onClick(() => { this.doRegister(); })
        .width('80%')
        .height(44);
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }
}
