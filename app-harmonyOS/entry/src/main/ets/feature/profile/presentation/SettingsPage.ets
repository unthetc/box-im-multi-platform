
import type { ApiResponse } from '../../../core/network/model/ApiResponse';
import {
  getUserInfoApi,
  modifyPwdApi,
  setAudioTipApi,
  setManualApproveApi,
  unregisterApi
} from '../../auth/data/api/AuthApi';
import { isApiSuccess } from '../../../core/network/model/ApiResponse';
import { Routes } from '../../../core/navigation/Routes';
import { authRepository } from '../../auth/data/repository/AuthRepositoryImpl';
import { TeenagerModePreferences } from '../../../core/common/preferences/TeenagerModePreferences';
import { SelfDestructPreferences, type SelfDestructState } from '../../../core/common/preferences/SelfDestructPreferences';
import { SelfDestructTimerContract as C } from '../../../core/common/preferences/SelfDestructTimerContract';
import { SubPageNavBar } from '../../../core/ui/component/SubPageNavBar';
import type { UserInfoResponse } from '../../auth/data/model/LoginResponse';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Component
export struct SettingsPage {
  onBack: () => void = () => {};
  
  @Prop @Watch('onResumeSigChanged') resumeSig: number = 0;
  
  securityOnlyEntry: boolean = false;
  private resManager: IResourceManager | null = null;
  @State showModifyPassword: boolean = false;
  @State oldPassword: string = '';
  @State newPassword: string = '';
  @State confirmPassword: string = '';
  @State modifyPwdError: string = '';
  @State modifyPwdSuccess: boolean = false;

  @State showAccountSecurity: boolean = false;
  @State showUnregisterDialog: boolean = false;
  @State showBatteryDialog: boolean = false;

  @State teenModeEnabled: boolean = false;
  @State isManualApprove: boolean = false;
  @State isAudioTip: boolean = true;
  @State selfDestructValueText: string = '';

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  onResumeSigChanged(): void {
    if (!this.securityOnlyEntry && !this.showAccountSecurity && !this.showModifyPassword) {
      void this.loadGeneralSettingsState();
    }
  }

  private formatSelfDestructSummary(s: SelfDestructState): string {
    if (s.option === C.OPTION_OFF) {
      return this.getStr($r('app.string.self_destruct_timer_off_display'));
    }
    if (s.option === C.OPTION_DAY) {
      return this.getStr($r('app.string.self_destruct_timer_1day_display'));
    }
    if (s.option === C.OPTION_WEEK) {
      return this.getStr($r('app.string.self_destruct_timer_1week_display'));
    }
    if (s.option === C.OPTION_MONTH) {
      return this.getStr($r('app.string.self_destruct_timer_1month_display'));
    }
    if (s.option === C.OPTION_CUSTOM) {
      const d = s.customDays > 0 ? s.customDays : 7;
      return this.getStr($r('app.string.self_destruct_timer_prefix_clear')) + String(d) +
        this.getStr($r('app.string.self_destruct_timer_day_unit'));
    }
    return '';
  }

  private async loadGeneralSettingsState(): Promise<void> {
    if (this.securityOnlyEntry) {
      return;
    }
    const teen = await TeenagerModePreferences.isEnabled();
    this.teenModeEnabled = teen;
    const sd = await SelfDestructPreferences.loadState();
    this.selfDestructValueText = this.formatSelfDestructSummary(sd);
    try {
      const res = await getUserInfoApi();
      if (isApiSuccess(res) && res.data != null) {
        const u = res.data as UserInfoResponse;
        this.isManualApprove = u.isManualApprove === true;
        this.isAudioTip = u.isAudioTip !== false;
      }
    } catch {
    }
  }

  private async submitModifyPwd(): Promise<void> {
    this.modifyPwdError = '';
    if (!this.oldPassword.trim()) {
      this.modifyPwdError = this.getStr($r('app.string.error_old_pwd_required'));
      return;
    }
    if (!this.newPassword.trim()) {
      this.modifyPwdError = this.getStr($r('app.string.error_new_pwd_required'));
      return;
    }
    if (this.newPassword !== this.confirmPassword) {
      this.modifyPwdError = this.getStr($r('app.string.error_pwd_mismatch'));
      return;
    }
    if (this.newPassword === this.oldPassword) {
      this.modifyPwdError = this.getStr($r('app.string.error_pwd_same'));
      return;
    }
    const res = await modifyPwdApi(this.oldPassword, this.newPassword, this.confirmPassword);
    if (isApiSuccess(res)) {
      this.modifyPwdSuccess = true;
      this.oldPassword = '';
      this.newPassword = '';
      this.confirmPassword = '';
      setTimeout((): void => {
        this.showModifyPassword = false;
        this.modifyPwdSuccess = false;
      }, 1500);
    } else {
      this.modifyPwdError = (res as ApiResponse<object>).message ?? this.getStr($r('app.string.error_modify_failed'));
    }
  }

  private async onManualApproveChange(v: boolean): Promise<void> {
    const prev = this.isManualApprove;
    this.isManualApprove = v;
    const res = await setManualApproveApi(v);
    if (!isApiSuccess(res)) {
      this.isManualApprove = prev;
      try {
        await this.getUIContext().getPromptAction().showToast({
          message: (res as ApiResponse<object>).message ?? this.getStr($r('app.string.error_modify_failed'))
        });
      } catch {
      }
    }
  }

  private async onAudioTipChange(v: boolean): Promise<void> {
    const prev = this.isAudioTip;
    this.isAudioTip = v;
    const res = await setAudioTipApi(v);
    if (!isApiSuccess(res)) {
      this.isAudioTip = prev;
      try {
        await this.getUIContext().getPromptAction().showToast({
          message: (res as ApiResponse<object>).message ?? this.getStr($r('app.string.error_modify_failed'))
        });
      } catch {
      }
    }
  }

  private async confirmUnregister(): Promise<void> {
    this.showUnregisterDialog = false;
    try {
      const res = await unregisterApi();
      if (isApiSuccess(res)) {
        authRepository.logout();
        AppStorage.setOrCreate('app_show_main', false);
      } else {
        try {
          await this.getUIContext().getPromptAction().showToast({
            message: (res as ApiResponse<object>).message ?? this.getStr($r('app.string.error_modify_failed'))
          });
        } catch {
        }
      }
    } catch {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
      } catch {
      }
    }
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) {
        this.resManager = ctxObj.resourceManager;
      }
    }
    if (this.securityOnlyEntry) {
      this.showAccountSecurity = true;
    } else {
      void this.loadGeneralSettingsState();
    }
  }

  @Builder
  SettingsSubNavBar(title: Resource, onBack: () => void) {
    SubPageNavBar({
      titleRes: title,
      onBack: onBack
    });
  }

  @Builder
  ArrowRow(title: Resource, valueText: string, onRowClick: () => void) {
    Row() {
      Text(title)
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
        .padding({ left: 16, top: 14, bottom: 14 });
      if (valueText.length > 0) {
        Text(valueText)
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .margin({ right: 6 });
      }
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(14)
        .fontColor([$r('app.color.text_tertiary')])
        .margin({ right: 14 });
    }
    .width('100%')
    .onClick(() => {
      onRowClick();
    });
  }

  build() {
    Stack() {
      Column() {
        if (this.showModifyPassword) {
          Column() {
            this.SettingsSubNavBar($r('app.string.security_change_password'), () => {
              this.showModifyPassword = false;
              this.modifyPwdError = '';
            });
            Column() {
              TextInput({ placeholder: $r('app.string.old_password_placeholder'), text: this.oldPassword })
                .type(InputType.Password)
                .onChange((v: string) => {
                  this.oldPassword = v;
                })
                .width('100%')
                .height(44)
                .margin(8);
              TextInput({ placeholder: $r('app.string.new_password_placeholder'), text: this.newPassword })
                .type(InputType.Password)
                .onChange((v: string) => {
                  this.newPassword = v;
                })
                .width('100%')
                .height(44)
                .margin(8);
              TextInput({ placeholder: $r('app.string.confirm_password_placeholder'), text: this.confirmPassword })
                .type(InputType.Password)
                .onChange((v: string) => {
                  this.confirmPassword = v;
                })
                .width('100%')
                .height(44)
                .margin(8);
              if (this.modifyPwdError) {
                Text(this.modifyPwdError)
                  .fontSize(14)
                  .fontColor($r('app.color.button_danger'))
                  .width('100%')
                  .margin(8);
              }
              if (this.modifyPwdSuccess) {
                Text($r('app.string.modify_password_success'))
                  .fontSize(14)
                  .fontColor($r('app.color.button_success'))
                  .width('100%')
                  .margin(8);
              }
              Button($r('app.string.submit'))
                .width('100%')
                .margin(8)
                .onClick(() => {
                  this.submitModifyPwd();
                });
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1);
          }
          .width('100%')
          .height('100%');
        } else if (this.showAccountSecurity) {
          Column() {
            this.SettingsSubNavBar($r('app.string.account_security'), () => {
              if (this.securityOnlyEntry) {
                this.onBack();
              } else {
                this.showAccountSecurity = false;
              }
            });
            Text($r('app.string.account_security_hint'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .margin(16);
            List() {
              ListItem() {
                Column() {
                  Text($r('app.string.security_change_password'))
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .width('100%');
                  Text($r('app.string.security_password_tip'))
                    .fontSize(13)
                    .fontColor($r('app.color.text_tertiary'))
                    .width('100%')
                    .margin({ top: 4 });
                }
                .alignItems(HorizontalAlign.Start)
                .padding(12);
              }
              .onClick(() => {
                this.showModifyPassword = true;
              });
              ListItem() {
                Column() {
                  Text($r('app.string.security_unregister'))
                    .fontSize(16)
                    .fontColor($r('app.color.button_danger'))
                    .width('100%');
                  Text($r('app.string.security_unregister_tip'))
                    .fontSize(13)
                    .fontColor($r('app.color.text_tertiary'))
                    .width('100%')
                    .margin({ top: 4 });
                }
                .alignItems(HorizontalAlign.Start)
                .padding(12);
              }
              .onClick(() => {
                this.showUnregisterDialog = true;
              });
            }
            .layoutWeight(1)
            .width('100%');
          }
          .width('100%')
          .layoutWeight(1);
        } else {
          Column() {
            SubPageNavBar({
              titleRes: $r('app.string.mine_settings'),
              onBack: () => {
                this.onBack();
              }
            });
            List() {
              ListItem() {
                this.ArrowRow(
                  $r('app.string.settings_teen_mode'),
                  this.teenModeEnabled ? this.getStr($r('app.string.setting_enabled')) : '',
                  () => {
                    this.getUIContext().getRouter().pushUrl({ url: Routes.TEENAGER_MODE });
                  }
                );
              }
              ListItem() {
                this.ArrowRow($r('app.string.setting_translate_language_packs'), '', () => {
                  this.getUIContext().getRouter().pushUrl({ url: Routes.TRANSLATE_MODEL });
                });
              }
              ListItem() {
                Row() {
                  Text($r('app.string.setting_friend_verify'))
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1)
                    .padding({ left: 16, top: 14, bottom: 14 });
                  Toggle({ type: ToggleType.Switch, isOn: this.isManualApprove })
                    .selectedColor($r('app.color.tab_selected'))
                    .margin({ right: 16 })
                    .onChange((isOn: boolean) => {
                      void this.onManualApproveChange(isOn);
                    });
                }
                .width('100%');
              }
              ListItem() {
                Row() {
                  Text($r('app.string.setting_audio_tip'))
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1)
                    .padding({ left: 16, top: 14, bottom: 14 });
                  Toggle({ type: ToggleType.Switch, isOn: this.isAudioTip })
                    .selectedColor($r('app.color.tab_selected'))
                    .margin({ right: 16 })
                    .onChange((isOn: boolean) => {
                      void this.onAudioTipChange(isOn);
                    });
                }
                .width('100%');
              }
              ListItem() {
                this.ArrowRow(
                  $r('app.string.setting_battery_optimization'),
                  '',
                  () => {
                    this.showBatteryDialog = true;
                  }
                );
              }
              ListItem() {
                this.ArrowRow($r('app.string.self_destruct_timer_title'), this.selfDestructValueText, () => {
                  this.getUIContext().getRouter().pushUrl({ url: Routes.SELF_DESTRUCT_TIMER });
                });
              }
            }
            .divider({
              strokeWidth: 0.5,
              color: $r('app.color.divider'),
              startMargin: 16,
              endMargin: 0
            })
            .layoutWeight(1)
            .width('100%');
          }
          .width('100%')
          .height('100%')
          .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean, currentRatio: number) => {
            if (isVisible && currentRatio >= 1.0 && !this.securityOnlyEntry) {
              void this.loadGeneralSettingsState();
            }
          });
        }
      }
      .width('100%')
      .height('100%');

      if (this.showBatteryDialog) {
        Column() {
          Column() {
            Text($r('app.string.battery_dialog_title'))
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .margin({ bottom: 12 });
            Text($r('app.string.battery_dialog_message'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .margin({ bottom: 20 });
            Row() {
              Button($r('app.string.cancel'))
                .layoutWeight(1)
                .margin({ right: 8 })
                .onClick(() => {
                  this.showBatteryDialog = false;
                });
              Button($r('app.string.battery_dialog_go_settings'))
                .layoutWeight(1)
                .fontColor($r('app.color.badge_text'))
                .backgroundColor($r('app.color.tab_selected'))
                .onClick(() => {
                  this.showBatteryDialog = false;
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

      if (this.showUnregisterDialog) {
        Column() {
          Column() {
            Text($r('app.string.security_unregister_confirm_title'))
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .margin({ bottom: 12 });
            Text($r('app.string.security_unregister_warning'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .margin({ bottom: 8 });
            Text($r('app.string.security_data_list_chat'))
              .fontSize(13)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%');
            Text($r('app.string.security_data_list_friend'))
              .fontSize(13)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%');
            Text($r('app.string.security_data_list_profile'))
              .fontSize(13)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
              .margin({ bottom: 8 });
            Text($r('app.string.security_unregister_final_warning'))
              .fontSize(14)
              .fontColor($r('app.color.button_danger'))
              .width('100%')
              .margin({ bottom: 20 });
            Row() {
              Button($r('app.string.cancel'))
                .layoutWeight(1)
                .margin({ right: 8 })
                .onClick(() => {
                  this.showUnregisterDialog = false;
                });
              Button($r('app.string.security_confirm_unregister'))
                .layoutWeight(1)
                .fontColor($r('app.color.badge_text'))
                .backgroundColor($r('app.color.button_danger'))
                .onClick(() => {
                  void this.confirmUnregister();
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
}
