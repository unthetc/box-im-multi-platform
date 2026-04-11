
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { getUserInfoApi, updateUserApi } from '../../feature/auth/data/api/AuthApi';
import type { UserInfoResponse } from '../../feature/auth/data/model/LoginResponse';
import { userInfoToUpdatePayload } from '../../feature/auth/data/model/UserUpdatePayload';
import { uploadAvatarImageApi } from '../../feature/chat/data/api/FileApi';
import { TokenManager, UserProfileSnapshot } from '../../core/common/manager/TokenManager';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { Routes } from '../../core/navigation/Routes';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

const NICK_MAX = 10;
const SIGN_MAX = 64;
const LABEL_W = 100;
const ROW_PAD_H = 20;
const ROW_PAD_V = 12;

@Entry
@Component
struct ProfileEditPage {
  @State loading: boolean = true;
  @State saving: boolean = false;
  @State uploadingAvatar: boolean = false;
  @State userNameDisplay: string = '';
  @State authStatusText: string = '';
  @State nickInput: string = '';
  @State sexValue: number = 0;
  @State signInput: string = '';
  @State headUrl: string = '';
  @State headThumbUrl: string = '';
  @State nickFocused: boolean = false;
  @State signFocused: boolean = false;
  private base: UserInfoResponse | null = null;
  private resManager: IResourceManager | null = null;
  private readonly sexGroup: string = 'profile_edit_sex';

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  private authStatusLabel(auth: number | null | undefined): string {
    const v = auth ?? 0;
    if (v === 1) {
      return this.getStr($r('app.string.auth_status_pending'));
    }
    if (v === 2) {
      return this.getStr($r('app.string.auth_status_verified'));
    }
    if (v === 3) {
      return this.getStr($r('app.string.auth_status_failed'));
    }
    return this.getStr($r('app.string.auth_status_unverified'));
  }

  private applyFromUser(u: UserInfoResponse): void {
    this.base = u;
    this.userNameDisplay = u.userName;
    this.authStatusText = this.authStatusLabel(u.authStatus);
    this.nickInput = u.nickName ?? '';
    this.sexValue = u.sex ?? 0;
    this.signInput = u.signature ?? '';
    this.headUrl = u.headImage ?? '';
    this.headThumbUrl = u.headImageThumb ?? u.headImage ?? '';
  }

  private async load(): Promise<void> {
    this.loading = true;
    try {
      const res = await getUserInfoApi();
      if (isApiSuccess(res) && res.data != null) {
        this.applyFromUser(res.data);
      }
    } catch (_e) {
    } finally {
      this.loading = false;
    }
  }

  private async pickAvatar(): Promise<void> {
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
      this.uploadingAvatar = true;
      const up = await uploadAvatarImageApi(res.photoUris[0]);
      this.uploadingAvatar = false;
      if (!isApiSuccess(up) || up.data == null) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
        } catch {
        }
        return;
      }
      const o = up.data.originUrl ?? '';
      const t = up.data.thumbUrl ?? o;
      this.headUrl = o;
      this.headThumbUrl = t;
    } catch (_e) {
      this.uploadingAvatar = false;
    }
  }

  private async submit(): Promise<void> {
    if (this.base == null) {
      return;
    }
    const nick = this.nickInput.trim().slice(0, NICK_MAX);
    const sig = this.signInput.trim().slice(0, SIGN_MAX);
    if (nick.length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_profile_nick_required') });
      } catch {
      }
      return;
    }
    this.saving = true;
    try {
      const merged: UserInfoResponse = {
        id: this.base.id,
        userName: this.base.userName,
        nickName: nick,
        headImage: this.headUrl.length > 0 ? this.headUrl : null,
        headImageThumb: this.headThumbUrl.length > 0 ? this.headThumbUrl : null,
        sex: this.sexValue,
        signature: sig.length > 0 ? sig : null,
        phone: this.base.phone ?? null,
        email: this.base.email ?? null,
        companyName: this.base.companyName ?? null,
        type: this.base.type ?? 1,
        isBanned: this.base.isBanned ?? false,
        reason: this.base.reason ?? null,
        isManualApprove: this.base.isManualApprove ?? false,
        isAudioTip: this.base.isAudioTip ?? false,
        status: this.base.status ?? 0,
        authStatus: this.base.authStatus ?? 0,
        online: this.base.online ?? null
      };
      const body = userInfoToUpdatePayload(merged);
      const res = await updateUserApi(body);
      if (isApiSuccess(res)) {
        TokenManager.saveUserProfile(
          new UserProfileSnapshot(
            merged.id,
            merged.userName,
            merged.nickName,
            merged.headImage,
            merged.headImageThumb ?? null,
            merged.sex ?? null,
            merged.signature ?? null
          )
        );
        GlobalStateManager.notifyRefreshUserInfo();
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.profile_save_success') });
        } catch {
        }
        this.getUIContext().getRouter().back();
      } else {
        const errMsg = res.message ?? '';
        try {
          await this.getUIContext().getPromptAction().showToast({
            message: errMsg.length > 0 ? errMsg : $r('app.string.error_modify_failed')
          });
        } catch {
        }
      }
    } catch (_e) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
      } catch {
      }
    } finally {
      this.saving = false;
    }
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const c = ctx as IContextWithResourceManager;
      if (c.resourceManager) {
        this.resManager = c.resourceManager;
      }
    }
    void this.load();
  }

  @Builder
  FormDividerLine() {
    Divider()
      .color($r('app.color.divider'))
      .strokeWidth(0.5)
      .margin({ left: ROW_PAD_H });
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.edit_profile_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      })
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP]);

      if (this.loading) {
        Text($r('app.string.placeholder_page_hint'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(16);
      } else {
        Scroll() {
          Column() {
            Row() {
              Text($r('app.string.edit_avatar'))
                .fontSize(16)
                .fontColor($r('app.color.text_primary'))
                .width(LABEL_W);
              Stack() {
                if (this.uploadingAvatar) {
                  LoadingProgress()
                    .width(28)
                    .height(28);
                } else if (this.headThumbUrl.length > 0) {
                  Image(this.headThumbUrl)
                    .width(60)
                    .height(60)
                    .borderRadius(30)
                    .objectFit(ImageFit.Cover);
                } else {
                  Text((this.nickInput.length > 0 ? this.nickInput.substring(0, 1) : 'U').toUpperCase())
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.tab_selected'));
                }
              }
              .width(60)
              .height(60)
              .borderRadius(30)
              .backgroundColor($r('app.color.background_white'))
              .alignContent(Alignment.Center);
            }
            .width('100%')
            .padding({
              left: ROW_PAD_H,
              right: ROW_PAD_H,
              top: ROW_PAD_V,
              bottom: ROW_PAD_V
            })
            .backgroundColor($r('app.color.background_white'))
            .justifyContent(FlexAlign.SpaceBetween)
            .onClick(() => {
              void this.pickAvatar();
            });

            this.FormDividerLine();

            Row() {
              Text($r('app.string.edit_username'))
                .fontSize(16)
                .fontColor($r('app.color.text_primary'))
                .width(LABEL_W);
              Text(this.userNameDisplay)
                .fontSize(16)
                .fontColor($r('app.color.text_tertiary'))
                .layoutWeight(1)
                .textAlign(TextAlign.End);
            }
            .width('100%')
            .padding({
              left: ROW_PAD_H,
              right: ROW_PAD_H,
              top: ROW_PAD_V,
              bottom: ROW_PAD_V
            })
            .backgroundColor($r('app.color.background_white'));

            this.FormDividerLine();

            Row() {
              Text($r('app.string.edit_realname'))
                .fontSize(16)
                .fontColor($r('app.color.text_primary'))
                .width(LABEL_W);
              Text(this.authStatusText)
                .fontSize(16)
                .fontColor($r('app.color.text_tertiary'))
                .layoutWeight(1)
                .textAlign(TextAlign.End);
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(14)
                .fontColor([$r('app.color.text_tertiary')])
                .margin({ left: 4 });
            }
            .width('100%')
            .padding({
              left: ROW_PAD_H,
              right: ROW_PAD_H,
              top: ROW_PAD_V,
              bottom: ROW_PAD_V
            })
            .backgroundColor($r('app.color.background_white'))
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.REAL_NAME });
            });

            this.FormDividerLine();

            Column() {
              Row() {
                Text($r('app.string.edit_nickname'))
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .width(LABEL_W);
                TextInput({
                  text: this.nickInput,
                  placeholder: $r('app.string.edit_nickname_hint')
                })
                  .maxLength(NICK_MAX)
                  .layoutWeight(1)
                  .textAlign(TextAlign.End)
                  .onChange((v: string) => {
                    this.nickInput = v;
                  })
                  .onFocus(() => {
                    this.nickFocused = true;
                  })
                  .onBlur(() => {
                    this.nickFocused = false;
                  });
              }
              .width('100%');
              if (this.nickFocused) {
                Text(this.getStr($r('app.string.profile_nick_length_hint')))
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
                  .width('100%')
                  .textAlign(TextAlign.End)
                  .margin({ top: 4 });
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding({
              left: ROW_PAD_H,
              right: ROW_PAD_H,
              top: ROW_PAD_V,
              bottom: ROW_PAD_V
            })
            .backgroundColor($r('app.color.background_white'));

            this.FormDividerLine();

            Row() {
              Text($r('app.string.edit_sex'))
                .fontSize(16)
                .fontColor($r('app.color.text_primary'))
                .width(LABEL_W);
              Row() {
                Radio({ value: '0', group: this.sexGroup })
                  .checked(this.sexValue === 0)
                  .onChange((ck: boolean) => {
                    if (ck) {
                      this.sexValue = 0;
                    }
                  });
                Text($r('app.string.edit_sex_male'))
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ right: 24 });
                Radio({ value: '1', group: this.sexGroup })
                  .checked(this.sexValue === 1)
                  .onChange((ck: boolean) => {
                    if (ck) {
                      this.sexValue = 1;
                    }
                  });
                Text($r('app.string.edit_sex_female'))
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'));
              }
              .layoutWeight(1)
              .justifyContent(FlexAlign.End);
            }
            .width('100%')
            .padding({
              left: ROW_PAD_H,
              right: ROW_PAD_H,
              top: ROW_PAD_V,
              bottom: ROW_PAD_V
            })
            .backgroundColor($r('app.color.background_white'));

            this.FormDividerLine();

            Column() {
              Row() {
                Text($r('app.string.edit_signature'))
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .width(LABEL_W);
                TextArea({
                  text: this.signInput,
                  placeholder: $r('app.string.edit_signature_hint')
                })
                  .maxLength(SIGN_MAX)
                  .layoutWeight(1)
                  .textAlign(TextAlign.End)
                  .height(80)
                  .onChange((v: string) => {
                    this.signInput = v;
                  })
                  .onFocus(() => {
                    this.signFocused = true;
                  })
                  .onBlur(() => {
                    this.signFocused = false;
                  });
              }
              .width('100%');
              if (this.signFocused) {
                Text(this.getStr($r('app.string.profile_signature_length_hint')))
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
                  .width('100%')
                  .textAlign(TextAlign.End)
                  .margin({ top: 4 });
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding({
              left: ROW_PAD_H,
              right: ROW_PAD_H,
              top: ROW_PAD_V,
              bottom: ROW_PAD_V
            })
            .backgroundColor($r('app.color.background_white'));

            Button(this.saving ? $r('app.string.profile_saving') : $r('app.string.submit'))
              .width('100%')
              .height(48)
              .borderRadius(24)
              .margin({ left: 20, right: 20, top: 20, bottom: 24 })
              .backgroundColor($r('app.color.tab_selected'))
              .enabled(!this.saving)
              .onClick(() => {
                void this.submit();
              });
          }
          .width('100%');
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor($r('app.color.background_default'));
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'))
    .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.KEYBOARD], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM]);
  }
}
