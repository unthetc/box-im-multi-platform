
import { TokenManager } from '../../core/common/manager/TokenManager';
import { AppConfig } from '../../core/common/config/AppConfig';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { buildQrImageUrl } from '../../core/common/util/QrCodeImageUrl';

function buildUserScanUrl(): string {
  const u = AppConfig.SCAN_URL.trim();
  const sep = u.indexOf('?') >= 0 ? '&' : '?';
  return `${u}${sep}scan=1&userId=${TokenManager.getUserId()}`;
}

@Entry
@Component
struct UserQrcodePage {
  @State scanContent: string = '';
  @State titleName: string = '';
  @State qrImageUrl: string = '';

  aboutToAppear(): void {
    this.scanContent = buildUserScanUrl();
    this.titleName = TokenManager.getNickName() || TokenManager.getUserName();
    this.qrImageUrl = buildQrImageUrl(this.scanContent, 240);
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.my_qrcode_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Column() {
        Text(this.titleName)
          .fontSize(18)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 16 });
        if (this.scanContent.length > 0) {
          if (this.qrImageUrl.length > 0) {
            Image(this.qrImageUrl)
              .width(240)
              .height(240)
              .borderRadius(12)
              .backgroundColor(Color.White);
          } else {
            Text(this.scanContent)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .padding(16)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .width('90%');
          }
        }
        Text($r('app.string.my_qrcode_tip'))
          .fontSize(12)
          .fontColor($r('app.color.text_tertiary'))
          .margin({ top: 16 })
          .padding({ left: 24, right: 24 });
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center);
    }
    .width('100%')
    .height('100%');
  }
}
