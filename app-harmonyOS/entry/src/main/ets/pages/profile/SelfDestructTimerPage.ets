
import { SelfDestructPreferences } from '../../core/common/preferences/SelfDestructPreferences';
import { SelfDestructTimerContract as C } from '../../core/common/preferences/SelfDestructTimerContract';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

const RADIO_GROUP: string = 'self_destruct_timer';

@Entry
@Component
struct SelfDestructTimerPage {
  @State savedOption: number = 0;
  @State savedCustomDays: number = 0;
  @State draftOption: number = 0;
  @State draftCustomDaysText: string = '7';
  @State showConfirm: boolean = false;

  private normalizedCustomDays(): number {
    const n = parseInt(this.draftCustomDaysText, 10);
    if (isNaN(n)) {
      return 1;
    }
    return Math.min(Math.max(n, 1), 365);
  }

  private isDraftChanged(): boolean {
    const norm = this.normalizedCustomDays();
    if (this.draftOption !== this.savedOption) {
      return true;
    }
    if (this.draftOption === C.OPTION_CUSTOM && norm !== this.savedCustomDays) {
      return true;
    }
    return false;
  }

  private isEnablingSave(): boolean {
    return this.draftOption !== C.OPTION_OFF;
  }

  aboutToAppear(): void {
    void this.loadInitial();
  }

  private async loadInitial(): Promise<void> {
    const s = await SelfDestructPreferences.loadState();
    this.savedOption = s.option;
    this.savedCustomDays = s.customDays;
    this.draftOption = s.option;
    this.draftCustomDaysText = String(s.customDays > 0 ? s.customDays : 7);
  }

  private async applySave(): Promise<void> {
    const norm = this.normalizedCustomDays();
    const ok = await SelfDestructPreferences.saveState(this.draftOption, norm);
    if (!ok) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
      } catch {
      }
      this.showConfirm = false;
      return;
    }
    const s = await SelfDestructPreferences.loadState();
    this.savedOption = s.option;
    this.savedCustomDays = s.customDays;
    this.showConfirm = false;
    this.getUIContext().getRouter().back();
  }

  @Builder
  OptionRadioRow(optionVal: number, title: Resource) {
    Row() {
      Radio({ value: String(optionVal), group: RADIO_GROUP })
        .checked(this.draftOption === optionVal)
        .onChange((isChecked: boolean) => {
          if (isChecked) {
            this.draftOption = optionVal;
          }
        });
      Text(title)
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .fontWeight(this.draftOption === optionVal ? FontWeight.Medium : FontWeight.Normal)
        .margin({ left: BoxImDimens.Spacing.md })
        .layoutWeight(1);
    }
    .width('100%')
    .padding({
      left: BoxImDimens.Spacing.md,
      right: BoxImDimens.Spacing.md,
      top: BoxImDimens.Spacing.md,
      bottom: BoxImDimens.Spacing.md
    })
    .onClick(() => {
      this.draftOption = optionVal;
    });
  }

  build() {
    Stack() {
      Column() {
        SubPageNavBar({
          titleRes: $r('app.string.self_destruct_timer_title'),
          onBack: () => {
            this.getUIContext().getRouter().back();
          }
        });

        Column() {
          this.OptionRadioRow(C.OPTION_OFF, $r('app.string.self_destruct_timer_off_option'));
          Divider().color($r('app.color.divider')).strokeWidth(0.5).margin({ left: BoxImDimens.Spacing.md });
          this.OptionRadioRow(C.OPTION_DAY, $r('app.string.self_destruct_timer_1day_option'));
          Divider().color($r('app.color.divider')).strokeWidth(0.5).margin({ left: BoxImDimens.Spacing.md });
          this.OptionRadioRow(C.OPTION_WEEK, $r('app.string.self_destruct_timer_1week_option'));
          Divider().color($r('app.color.divider')).strokeWidth(0.5).margin({ left: BoxImDimens.Spacing.md });
          this.OptionRadioRow(C.OPTION_MONTH, $r('app.string.self_destruct_timer_1month_option'));
          Divider().color($r('app.color.divider')).strokeWidth(0.5).margin({ left: BoxImDimens.Spacing.md });
          this.OptionRadioRow(C.OPTION_CUSTOM, $r('app.string.self_destruct_timer_custom_option'));

          if (this.draftOption === C.OPTION_CUSTOM) {
            Column() {
              TextInput({ text: this.draftCustomDaysText, placeholder: $r('app.string.self_destruct_timer_custom_days_label') })
                .type(InputType.Number)
                .onChange((v: string) => {
                  let s = '';
                  for (let i = 0; i < v.length; i++) {
                    const c = v.charAt(i);
                    if (c >= '0' && c <= '9') {
                      s += c;
                    }
                  }
                  this.draftCustomDaysText = s.length > 0 ? s : '1';
                })
                .width('100%')
                .height(44)
                .margin({ bottom: BoxImDimens.Spacing.md });
              Row() {
                Text($r('app.string.self_destruct_timer_prefix_clear'))
                  .fontSize(14)
                  .fontColor($r('app.color.text_tertiary'));
                Text(String(this.normalizedCustomDays()))
                  .fontSize(14)
                  .fontColor($r('app.color.text_tertiary'));
                Text($r('app.string.self_destruct_timer_day_unit'))
                  .fontSize(14)
                  .fontColor($r('app.color.text_tertiary'));
              }
            }
            .width('100%')
            .padding({
              left: BoxImDimens.Spacing.md,
              right: BoxImDimens.Spacing.md,
              top: BoxImDimens.Spacing.sm,
              bottom: BoxImDimens.Spacing.md
            });
          }
        }
        .width('100%')
        .margin({
          top: BoxImDimens.Spacing.md,
          left: BoxImDimens.Spacing.md,
          right: BoxImDimens.Spacing.md
        })
        .borderRadius(BoxImDimens.Radius.md)
        .backgroundColor($r('app.color.background_white'));

        Button($r('app.string.save'))
          .width('100%')
          .margin({
            top: BoxImDimens.Spacing.md,
            left: BoxImDimens.Spacing.lg,
            right: BoxImDimens.Spacing.lg
          })
          .enabled(this.isDraftChanged())
          .onClick(() => {
            if (this.isDraftChanged()) {
              this.showConfirm = true;
            }
          });

        Column()
          .layoutWeight(1)
          .width('100%');
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.background_default'))
      .alignItems(HorizontalAlign.Center);

      if (this.showConfirm) {
        Column() {
          Column() {
            Text(this.isEnablingSave() ? $r('app.string.self_destruct_timer_confirm_enable_title') :
              $r('app.string.self_destruct_timer_confirm_disable_title'))
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .margin({ bottom: 12 });
            Text(this.isEnablingSave() ? $r('app.string.self_destruct_timer_confirm_enable_message') :
              $r('app.string.self_destruct_timer_confirm_disable_message'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .margin({ bottom: 20 });
            Row() {
              Button($r('app.string.cancel'))
                .layoutWeight(1)
                .margin({ right: 8 })
                .onClick(() => {
                  this.showConfirm = false;
                });
              Button($r('app.string.confirm'))
                .layoutWeight(1)
                .fontColor($r('app.color.badge_text'))
                .backgroundColor($r('app.color.tab_selected'))
                .onClick(() => {
                  void this.applySave();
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
