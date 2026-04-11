
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct ChatSystemContentPage {
  @State title: string = '';
  @State body: string = '';
  @State rawContent: string = '';
  @State sendTime: number = 0;

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    this.title = (p['title'] as string) ?? '';
    this.body = (p['body'] as string) ?? '';
    const raw = p['rawContent'] as string | undefined;
    this.rawContent = raw != null ? decodeURIComponent(raw) : '';
    const st = p['sendTime'] as string | undefined;
    if (st != null && st.length > 0) {
      const n = parseInt(st, 10);
      this.sendTime = isNaN(n) ? 0 : n;
    } else {
      this.sendTime = 0;
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.system_message'),
        titleOverride: this.title.trim().length > 0 ? this.title : '',
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Scroll() {
        Column() {
          if (this.title.length > 0) {
            Text(this.title)
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .margin(16);
          }
          Text(this.body)
            .fontSize(15)
            .fontColor($r('app.color.text_secondary'))
            .margin({ left: 16, right: 16 });
          if (this.rawContent.length > 0 && this.rawContent !== this.body) {
            Text(this.rawContent)
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .margin(16);
          }
          if (this.sendTime > 0) {
            Text(String(this.sendTime))
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .margin(16);
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start);
      }
      .layoutWeight(1)
      .width('100%');
    }
    .width('100%')
    .height('100%');
  }
}
