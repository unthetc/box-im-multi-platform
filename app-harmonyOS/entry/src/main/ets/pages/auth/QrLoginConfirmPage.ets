
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct QrLoginConfirmPage {
  @State qrCode: string = '';

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    const q = p['qrCode'] as string | undefined;
    this.qrCode = q ?? '';
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.qr_login_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });
      Text($r('app.string.placeholder_page_hint'))
        .fontSize(14)
        .fontColor($r('app.color.text_tertiary'))
        .padding(16);
      if (this.qrCode.length > 0) {
        Text(this.qrCode)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(3)
          .padding(12);
      }
      Button($r('app.string.confirm'))
        .width('80%')
        .margin(12)
        .enabled(false);
    }
    .width('100%')
    .height('100%');
  }
}
