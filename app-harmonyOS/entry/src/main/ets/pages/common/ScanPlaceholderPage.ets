
import { Routes } from '../../core/navigation/Routes';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

interface IScanResult {
  originalValue?: string;
  result?: string;
}

@Entry
@Component
struct ScanPlaceholderPage {
  private async startScan(): Promise<void> {
    
    return;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.scan'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });
      Button($r('app.string.scan_start'))
        .width('80%')
        .margin(24)
        .onClick(() => { void this.startScan(); });
      Text($r('app.string.placeholder_page_hint'))
        .fontSize(12)
        .fontColor($r('app.color.text_tertiary'))
        .padding(16);
    }
    .width('100%')
    .height('100%');
  }
}
