import emitter from '@ohos.events.emitter';
import pasteboard from '@ohos.pasteboard';
import { OCR_RESULT_SEND_EVENT_ID } from '../../core/common/event/OcrResultEvents';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

function decodeParam(p: Record<string, Object>, key: string): string {
  const v = p[key] as string | undefined;
  if (v == null) return '';
  try {
    return decodeURIComponent(v);
  } catch {
    return v;
  }
}

@Entry
@Component
struct OcrResultPage {
  @State text: string = '';

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    this.text = decodeParam(p, 'text');
  }

  private copy(): void {
    const t = this.text.trim();
    if (t.length === 0) return;
    try {
      const d = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, t);
      pasteboard.getSystemPasteboard().setData(d);
      void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.copied') });
    } catch {
    }
  }

  private sendToChat(): void {
    const t = this.text.trim();
    if (t.length === 0) return;
    emitter.emit(String(OCR_RESULT_SEND_EVENT_ID), { data: { text: t } });
    this.getUIContext().getRouter().back();
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.ocr_result_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      TextArea({ text: this.text, placeholder: $r('app.string.ocr_result_empty') })
        .layoutWeight(1)
        .width('92%')
        .margin({ top: 12, bottom: 12 })
        .onChange((v: string) => { this.text = v; });

      Row() {
        Button($r('app.string.copy'))
          .layoutWeight(1)
          .margin({ right: 8 })
          .onClick(() => this.copy());
        Button($r('app.string.send'))
          .layoutWeight(1)
          .onClick(() => this.sendToChat());
      }
      .width('92%')
      .padding({ bottom: 16 });
    }
    .width('100%')
    .height('100%');
  }
}

