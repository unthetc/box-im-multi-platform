
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { resetPwdApi } from '../../feature/auth/data/api/AuthApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';

@Entry
@Component
struct ResetPasswordPage {
  @State mode: string = 'phone';
  @State phone: string = '';
  @State email: string = '';
  @State code: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State errorText: string = '';
  @State loading: boolean = false;

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    const m = p['mode'] as string | undefined;
    if (m != null && m.length > 0) {
      this.mode = m;
    }
  }

  async submit(): Promise<void> {
    this.errorText = '';
    if (this.password !== this.confirmPassword) {
      this.errorText = this.errorPwdMismatchStr();
      return;
    }
    this.loading = true;
    try {
      const res = await resetPwdApi({
        mode: this.mode,
        phone: this.mode === 'phone' ? this.phone.trim() : undefined,
        email: this.mode === 'email' ? this.email.trim() : undefined,
        code: this.code.trim(),
        password: this.password,
        confirmPassword: this.confirmPassword
      });
      if (isApiSuccess(res)) {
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
        titleRes: $r('app.string.reset_password_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.mode === 'phone') {
        TextInput({ placeholder: $r('app.string.phone_placeholder'), text: this.phone })
          .width('90%')
          .margin(8)
          .onChange((v: string) => {
            this.phone = v;
          });
      } else {
        TextInput({ placeholder: $r('app.string.email_placeholder'), text: this.email })
          .width('90%')
          .margin(8)
          .onChange((v: string) => {
            this.email = v;
          });
      }
      TextInput({ placeholder: $r('app.string.code_placeholder'), text: this.code })
        .width('90%')
        .margin(8)
        .onChange((v: string) => {
          this.code = v;
        });
      TextInput({ placeholder: $r('app.string.new_password_placeholder'), text: this.password })
        .width('90%')
        .type(InputType.Password)
        .margin(8)
        .onChange((v: string) => {
          this.password = v;
        });
      TextInput({ placeholder: $r('app.string.confirm_password_placeholder'), text: this.confirmPassword })
        .width('90%')
        .type(InputType.Password)
        .margin(8)
        .onChange((v: string) => {
          this.confirmPassword = v;
        });
      if (this.errorText.length > 0) {
        Text(this.errorText)
          .fontColor($r('app.color.error'))
          .fontSize(14)
          .margin(8);
      }
      Button(this.loading ? $r('app.string.loading') : $r('app.string.submit'))
        .width('90%')
        .margin(16)
        .enabled(!this.loading)
        .onClick(() => {
          void this.submit();
        });
      Text($r('app.string.reset_pwd_code_hint'))
        .fontSize(12)
        .fontColor($r('app.color.text_tertiary'))
        .padding(12);
    }
    .width('100%')
    .height('100%');
  }

  private errorPwdMismatchStr(): string {
    return String($r('app.string.error_pwd_mismatch'));
  }
}
