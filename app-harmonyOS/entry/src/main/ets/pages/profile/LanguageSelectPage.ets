
import { AppSettingsPreferences } from '../../core/common/preferences/AppSettingsPreferences';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct LanguageSelectPage {
  @State private selectedTag: string = '';

  aboutToAppear(): void {
    void this.reloadSelection();
  }

  private async reloadSelection(): Promise<void> {
    this.selectedTag = await AppSettingsPreferences.getAppLanguageTag();
  }

  private async choose(tag: string): Promise<void> {
    await AppSettingsPreferences.setAppLanguageTag(tag);
    this.selectedTag = tag;
    try {
      await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.settings_restart_for_language') });
    } catch {
    }
  }

  @Builder
  OptionRow(label: Resource, tag: string) {
    Row() {
      Text(label)
        .fontSize(16)
        .fontColor(this.selectedTag === tag ? $r('app.color.tab_selected') : $r('app.color.text_primary'))
        .fontWeight(this.selectedTag === tag ? FontWeight.Medium : FontWeight.Normal)
        .layoutWeight(1);
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(() => {
      void this.choose(tag);
    });
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.language_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });
      Column() {
        this.OptionRow($r('app.string.settings_lang_system'), '');
        Divider().color($r('app.color.divider')).strokeWidth(0.5);
        this.OptionRow($r('app.string.settings_lang_zh'), 'zh_CN');
        Divider().color($r('app.color.divider')).strokeWidth(0.5);
        this.OptionRow($r('app.string.settings_lang_en'), 'en_US');
      }
      .width('100%')
      .backgroundColor($r('app.color.background_white'))
      .margin({ top: 12, left: 0, right: 0 });
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .backgroundColor($r('app.color.background_default'));
  }
}
