
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import {
  getRealNameAuthInfoApi,
  submitRealNameAuthApi,
  type RealNameAuthInfoDto
} from '../../feature/auth/data/api/RealNameApi';
import { uploadAvatarImageApi } from '../../feature/chat/data/api/FileApi';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { Routes } from '../../core/navigation/Routes';

function formatIdCardMasked(idCard: string): string {
  const s = (idCard ?? '').trim();
  if (s.length <= 8) {
    return s;
  }
  return s.substring(0, 4) + '********' + s.substring(s.length - 4);
}

@Entry
@Component
struct RealNamePlaceholderPage {
  @State loading: boolean = true;
  @State submitting: boolean = false;
  @State authInfo: RealNameAuthInfoDto | null = null;
  @State showForm: boolean = false;
  @State formRealName: string = '';
  @State formIdCard: string = '';
  @State formFront: string = '';
  @State formBack: string = '';

  aboutToAppear(): void {
    void this.loadAuth();
  }

  private async loadAuth(): Promise<void> {
    this.loading = true;
    try {
      const res = await getRealNameAuthInfoApi();
      if (isApiSuccess(res) && res.data != null) {
        const d = res.data;
        this.authInfo = d;
        this.showForm = d.authStatus === 0;
        this.formRealName = d.realName ?? '';
        this.formIdCard = d.idCardNumber ?? '';
        this.formFront = d.idCardFront ?? '';
        this.formBack = d.idCardBack ?? '';
      } else {
        this.authInfo = { authStatus: 0 };
        this.showForm = true;
      }
    } catch {
      this.authInfo = { authStatus: 0 };
      this.showForm = true;
    } finally {
      this.loading = false;
    }
  }

  private async pickIdImage(isFront: boolean): Promise<void> {
    try {
      const opt: photoAccessHelper.PhotoSelectOptions = {
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      };
      const view = new photoAccessHelper.PhotoViewPicker();
      const res = await view.select(opt);
      if (res == null || res.photoUris == null || res.photoUris.length === 0) {
        return;
      }
      const up = await uploadAvatarImageApi(res.photoUris[0]);
      if (!isApiSuccess(up) || up.data == null) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
        } catch {
        }
        return;
      }
      const url = up.data.originUrl ?? up.data.thumbUrl ?? '';
      if (isFront) {
        this.formFront = url;
      } else {
        this.formBack = url;
      }
    } catch {
    }
  }

  private async onSubmit(): Promise<void> {
    const name = this.formRealName.trim();
    const idn = this.formIdCard.trim();
    if (name.length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.real_name_please_name') });
      } catch {
      }
      return;
    }
    if (idn.length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.real_name_please_id') });
      } catch {
      }
      return;
    }
    const idCardRegex = /(^\d{15}$)|(^\d{18}$)|(^\d{17}(\d|X|x)$)/;
    if (!idCardRegex.test(idn)) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.real_name_id_format_error') });
      } catch {
      }
      return;
    }
    if (this.formFront.trim().length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.real_name_please_front') });
      } catch {
      }
      return;
    }
    if (this.formBack.trim().length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.real_name_please_back') });
      } catch {
      }
      return;
    }
    this.submitting = true;
    try {
      const res = await submitRealNameAuthApi({
        realName: name,
        idCardNumber: idn,
        idCardFront: this.formFront.trim(),
        idCardBack: this.formBack.trim()
      });
      if (isApiSuccess(res)) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.real_name_submit_success') });
        } catch {
        }
        GlobalStateManager.notifyRefreshUserInfo();
        this.showForm = false;
        await this.loadAuth();
      } else {
        const errMsg = res.message ?? '';
        try {
          await this.getUIContext().getPromptAction().showToast({
            message: errMsg.length > 0 ? errMsg : $r('app.string.error_modify_failed')
          });
        } catch {
        }
      }
    } catch {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
      } catch {
      }
    } finally {
      this.submitting = false;
    }
  }

  @Builder
  IdPhotoSlot(url: string, isFront: boolean, label: Resource) {
    Column() {
      Text(label)
        .fontSize(14)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
        .margin({ bottom: 8 });
      if (url.length === 0) {
        Column() {
          SymbolGlyph($r('sys.symbol.picture'))
            .fontSize(36)
            .fontColor([$r('app.color.text_tertiary')]);
          Text($r('app.string.real_name_tap_upload'))
            .fontSize(13)
            .fontColor($r('app.color.text_tertiary'))
            .margin({ top: 6 });
        }
        .width('100%')
        .height(120)
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.background_default'))
        .borderRadius(BoxImDimens.Radius.md)
        .onClick(() => {
          void this.pickIdImage(isFront);
        });
      } else {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(url)
            .width('100%')
            .height(120)
            .objectFit(ImageFit.Cover)
            .borderRadius(BoxImDimens.Radius.md)
            .onClick(() => {
              try {
                this.getUIContext().getRouter().pushUrl({
                  url: Routes.IMAGE_PREVIEW,
                  params: { url: encodeURIComponent(url) }
                });
              } catch {
              }
            });
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(14)
              .fontColor([Color.White]);
          }
          .width(28)
          .height(28)
          .backgroundColor($r('app.color.overlay_scrim'))
          .margin({ top: 6, right: 6 })
          .onClick(() => {
            if (isFront) {
              this.formFront = '';
            } else {
              this.formBack = '';
            }
          });
        }
        .width('100%');
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ bottom: BoxImDimens.Spacing.lg });
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.settings_real_name'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      })
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP]);

      if (this.loading) {
        Text($r('app.string.placeholder_page_hint'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(20);
      } else if (this.authInfo != null && !this.showForm) {
        Scroll() {
          Column() {
            if (this.authInfo.authStatus === 2) {
              SymbolGlyph($r('sys.symbol.checkmark_circle_fill'))
                .fontSize(56)
                .fontColor([$r('app.color.button_success')])
                .margin({ top: 32 });
              Text($r('app.string.real_name_status_verified'))
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .margin({ top: 16 });
            } else if (this.authInfo.authStatus === 1) {
              SymbolGlyph($r('sys.symbol.clock'))
                .fontSize(56)
                .fontColor([$r('app.color.text_secondary')])
                .margin({ top: 32 });
              Text($r('app.string.real_name_status_verifying'))
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .margin({ top: 16 });
              Text($r('app.string.real_name_status_verifying_desc'))
                .fontSize(14)
                .fontColor($r('app.color.text_secondary'))
                .margin({ top: 8 })
                .textAlign(TextAlign.Center);
            } else if (this.authInfo.authStatus === 3) {
              SymbolGlyph($r('sys.symbol.exclamationmark_circle_fill'))
                .fontSize(56)
                .fontColor([$r('app.color.error')])
                .margin({ top: 32 });
              Text($r('app.string.real_name_status_failed'))
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .margin({ top: 16 });
              if ((this.authInfo.failReason ?? '').length > 0) {
                Text($r('app.string.real_name_fail_reason') + (this.authInfo.failReason ?? ''))
                  .fontSize(14)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 8 })
                  .textAlign(TextAlign.Center);
              }
            }

            if (this.authInfo.authStatus === 2 || this.authInfo.authStatus === 1) {
              Column() {
                Row() {
                  Text($r('app.string.real_name_field_name'))
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                    .width(100);
                  Text(this.authInfo.realName ?? '')
                    .fontSize(14)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1);
                }
                .width('100%')
                .margin({ top: 24 });
                Row() {
                  Text($r('app.string.real_name_label_id_masked'))
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                    .width(100);
                  Text(formatIdCardMasked(this.authInfo.idCardNumber ?? ''))
                    .fontSize(14)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1);
                }
                .width('100%')
                .margin({ top: 12 });
              }
              .width('100%')
              .padding(BoxImDimens.Spacing.lg)
              .margin({ top: 16 })
              .backgroundColor($r('app.color.background_white'))
              .borderRadius(BoxImDimens.Radius.md);
            }

            if (this.authInfo.authStatus === 1 || this.authInfo.authStatus === 3) {
              Button($r('app.string.real_name_resubmit'))
                .width('100%')
                .margin({ top: 24, left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg })
                .backgroundColor($r('app.color.tab_selected'))
                .onClick(() => {
                  this.showForm = true;
                });
            }
          }
          .width('100%')
          .padding(BoxImDimens.Spacing.lg)
          .alignItems(HorizontalAlign.Center);
        }
        .layoutWeight(1)
        .width('100%');
      } else {
        Scroll() {
          Column() {
            Row() {
              SymbolGlyph($r('sys.symbol.exclamationmark_circle'))
                .fontSize(18)
                .fontColor([$r('app.color.text_secondary')])
                .margin({ right: 6 });
              Text($r('app.string.real_name_upload_tip'))
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
                .layoutWeight(1);
            }
            .width('100%')
            .padding(BoxImDimens.Spacing.md)
            .backgroundColor($r('app.color.chat_quote_background'))
            .borderRadius(BoxImDimens.Radius.md)
            .margin({ bottom: BoxImDimens.Spacing.lg });

            Text($r('app.string.real_name_field_name'))
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .width('100%');
            TextInput({ text: this.formRealName, placeholder: $r('app.string.real_name_placeholder_name') })
              .width('100%')
              .height(44)
              .margin({ top: 6, bottom: BoxImDimens.Spacing.lg })
              .onChange((v: string) => {
                this.formRealName = v;
              });

            Text($r('app.string.real_name_field_id'))
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .width('100%');
            TextInput({ text: this.formIdCard, placeholder: $r('app.string.real_name_placeholder_id') })
              .width('100%')
              .height(44)
              .margin({ top: 6, bottom: BoxImDimens.Spacing.lg })
              .onChange((v: string) => {
                this.formIdCard = v;
              });

            this.IdPhotoSlot(this.formFront, true, $r('app.string.real_name_field_front'));
            this.IdPhotoSlot(this.formBack, false, $r('app.string.real_name_field_back'));

            Button(this.submitting ? $r('app.string.profile_saving') : $r('app.string.real_name_submit_auth'))
              .width('100%')
              .height(48)
              .margin({ top: 8, bottom: 32 })
              .backgroundColor($r('app.color.tab_selected'))
              .enabled(!this.submitting)
              .onClick(() => {
                void this.onSubmit();
              });
          }
          .width('100%')
          .padding(BoxImDimens.Spacing.lg);
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'))
    .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.KEYBOARD], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM]);
  }
}
