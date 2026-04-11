
import { AppSettingsPreferences } from '../../core/common/preferences/AppSettingsPreferences';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

const MODEL_OFF = 'off';
const MODEL_LOCAL = 'local_stub';
const MODEL_CLOUD = 'cloud_stub';

@Entry
@Component
struct TranslateModelPlaceholderPage {
  @State currentKey: string = MODEL_OFF;
  @State loading: boolean = true;

  aboutToAppear(): void {
    void AppSettingsPreferences.getTranslateModelKey().then((k: string) => {
      this.currentKey = k.length > 0 ? k : MODEL_OFF;
      this.loading = false;
    });
  }

  private async pick(key: string): Promise<void> {
    this.currentKey = key;
    await AppSettingsPreferences.setTranslateModelKey(key === MODEL_OFF ? '' : key);
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.setting_translate_language_packs'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading'))
          .padding(20)
          .fontColor($r('app.color.text_secondary'));
      } else {
        Text($r('app.string.translate_model_hint'))
          .fontSize(13)
          .fontColor($r('app.color.text_tertiary'))
          .padding({ left: 16, right: 16, top: 8, bottom: 12 });
        List() {
          ListItem() {
            Row() {
              Text($r('app.string.translate_model_off'))
                .fontSize(16)
                .layoutWeight(1);
              if (this.currentKey === MODEL_OFF || this.currentKey.length === 0) {
                Text($r('app.string.translate_model_selected'))
                  .fontSize(12)
                  .fontColor($r('app.color.tab_selected'));
              }
            }
            .width('100%')
            .padding(14)
            .onClick(() => { void this.pick(MODEL_OFF); });
          }
          ListItem() {
            Row() {
              Text($r('app.string.translate_model_local_stub'))
                .fontSize(16)
                .layoutWeight(1);
              if (this.currentKey === MODEL_LOCAL) {
                Text($r('app.string.translate_model_selected'))
                  .fontSize(12)
                  .fontColor($r('app.color.tab_selected'));
              }
            }
            .width('100%')
            .padding(14)
            .onClick(() => { void this.pick(MODEL_LOCAL); });
          }
          ListItem() {
            Row() {
              Text($r('app.string.translate_model_cloud_stub'))
                .fontSize(16)
                .layoutWeight(1);
              if (this.currentKey === MODEL_CLOUD) {
                Text($r('app.string.translate_model_selected'))
                  .fontSize(12)
                  .fontColor($r('app.color.tab_selected'));
              }
            }
            .width('100%')
            .padding(14)
            .onClick(() => { void this.pick(MODEL_CLOUD); });
          }
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%');
  }
}
