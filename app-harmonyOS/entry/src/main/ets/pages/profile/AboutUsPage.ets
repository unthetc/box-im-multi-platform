
import bundleManager from '@ohos.bundle.bundleManager';
import common from '@ohos.app.ability.common';
import Want from '@ohos.app.ability.Want';
import { getAppContext } from '../../core/common/AppContextHolder';
import { AppConfig } from '../../core/common/config/AppConfig';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct AboutUsPage {
  @State versionName: string = '';

  aboutToAppear(): void {
    try {
      bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT)
        .then((info: bundleManager.BundleInfo) => {
          this.versionName = info.versionName ?? '';
        })
        .catch(() => {
        });
    } catch (_e) {
    }
  }

  private async openUrl(url: string): Promise<void> {
    if (url.length === 0) {
      return;
    }
    const ctx = getAppContext() as common.UIAbilityContext | null;
    if (ctx == null) {
      return;
    }
    try {
      const want: Want = {
        action: 'ohos.want.action.viewData',
        uri: url
      };
      await ctx.startAbility(want);
    } catch (_e) {
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.about_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Row() {
        Text($r('app.string.about_version_label'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'));
        Text(this.versionName)
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .margin({ left: 6 });
      }
      .margin(24);

      Button($r('app.string.about_user_agreement'))
        .width('86%')
        .margin(8)
        .onClick(() => { void this.openUrl(AppConfig.PROTOCOL_URL); });

      Button($r('app.string.about_privacy_policy'))
        .width('86%')
        .margin(8)
        .onClick(() => { void this.openUrl(AppConfig.PRIVACY_URL); });
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center);
  }
}
