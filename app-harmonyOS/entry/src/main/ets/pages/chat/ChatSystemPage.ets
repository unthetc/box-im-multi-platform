
import {
  getSystemMessages,
  addSystemMessagesListener,
  removeSystemMessagesListener,
  type SystemMessageEntry
} from '../../core/common/state/SystemMessageStore';
import { Routes } from '../../core/navigation/Routes';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct ChatSystemPage {
  @State items: SystemMessageEntry[] = [];
  private refreshCb: () => void = () => {
    this.items = getSystemMessages();
  };

  aboutToAppear(): void {
    this.items = getSystemMessages();
    addSystemMessagesListener(this.refreshCb);
  }

  aboutToDisappear(): void {
    removeSystemMessagesListener(this.refreshCb);
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.system_message'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.items.length === 0) {
        Text($r('app.string.system_message_placeholder'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      } else {
        List() {
          ForEach(this.items, (e: SystemMessageEntry) => {
            ListItem() {
              Column() {
                if (e.title.length > 0) {
                  Text(e.title)
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(2);
                }
                Text(e.body)
                  .fontSize(14)
                  .fontColor($r('app.color.text_secondary'))
                  .maxLines(6)
                  .margin({ top: 4 });
              }
              .alignItems(HorizontalAlign.Start)
              .padding(12)
              .width('100%')
              .onClick(() => {
                const raw = e.rawContent ?? e.body;
                this.getUIContext().getRouter().pushUrl({
                  url: Routes.CHAT_SYSTEM_CONTENT,
                  params: {
                    title: e.title,
                    body: e.body,
                    sendTime: String(e.sendTime),
                    rawContent: encodeURIComponent(raw)
                  }
                });
              });
            }
          }, (e: SystemMessageEntry) => String(e.id) + '_' + e.sendTime);
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%');
  }
}
