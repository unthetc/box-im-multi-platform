
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import type { Message } from '../../core/domain/model/Message';
import { MessageType } from '../../core/common/constants/MessageConstants';
import { CHAT_MESSAGE_PAGE_SIZE } from '../../core/common/constants/ChatPagingConstants';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import {
  exitHistoryStackOpenChatAtMessage,
  parseBackStepsToMainParam
} from './ChatNavigationPending';
import {
  parseImageThumbUrl,
  parseVideoCoverUrlFromContent
} from '../../core/common/util/ChatMessageMediaParse';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

interface MediaCell {
  messageId: number;
  sendTime: number;
  thumbUrl: string;
  isVideo: boolean;
}

async function loadAllMessagesDeep(chatId: string): Promise<Message[]> {
  for (let r = 0; r < 200; r++) {
    const list = await chatRepository.getMessages(chatId);
    if (list.length === 0) {
      break;
    }
    const oldest = list[0].sendTime;
    const n = await chatRepository.loadOlderMessagesBefore(chatId, oldest);
    if (n < CHAT_MESSAGE_PAGE_SIZE) {
      break;
    }
  }
  return await chatRepository.getMessages(chatId);
}

@Entry
@Component
struct ChatHistoryImagePage {
  @State chatId: string = '';
  @State loading: boolean = true;
  @State cells: MediaCell[] = [];
  private backStepsToMain: number = 1;

  aboutToAppear(): void {
    const params = this.getUIContext().getRouter().getParams() as Record<string, string | Object> | undefined;
    const cid = params != null ? (params['chatId'] as string) : '';
    this.chatId = cid != null ? cid : '';
    this.backStepsToMain = parseBackStepsToMainParam(params != null ? params['backStepsToMain'] : undefined);
    if (this.chatId.length > 0) {
      void this.load();
    } else {
      this.loading = false;
    }
  }

  private async load(): Promise<void> {
    this.loading = true;
    try {
      const all = await loadAllMessagesDeep(this.chatId);
      const out: MediaCell[] = [];
      for (let i = 0; i < all.length; i++) {
        const m = all[i];
        if (m.id <= 0) {
          continue;
        }
        if (m.type === MessageType.IMAGE) {
          const u = parseImageThumbUrl(m.content ?? '');
          if (u.length > 0) {
            out.push({ messageId: m.id, sendTime: m.sendTime, thumbUrl: u, isVideo: false });
          }
        } else if (m.type === MessageType.VIDEO) {
          const u = parseVideoCoverUrlFromContent(m.content ?? '');
          if (u.length > 0) {
            out.push({ messageId: m.id, sendTime: m.sendTime, thumbUrl: u, isVideo: true });
          }
        }
      }
      out.sort((a: MediaCell, b: MediaCell) => b.sendTime - a.sendTime);
      this.cells = out;
    } finally {
      this.loading = false;
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.chat_history_image_video'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        LoadingProgress().width(32).height(32).margin({ top: 40 });
      } else if (this.cells.length === 0) {
        Text($r('app.string.no_message'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .margin({ top: 40 });
      } else {
        Grid() {
          ForEach(this.cells, (c: MediaCell) => {
            GridItem() {
              Stack({ alignContent: Alignment.Center }) {
                Image(c.thumbUrl)
                  .width('100%')
                  .aspectRatio(1)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(BoxImDimens.Radius.sm);
                if (c.isVideo) {
                  SymbolGlyph($r('sys.symbol.play_fill'))
                    .fontSize(36)
                    .fontColor([Color.White]);
                }
              }
              .width('100%')
              .onClick(() => {
                exitHistoryStackOpenChatAtMessage((): void => {
                  this.getUIContext().getRouter().back();
                }, this.chatId, c.messageId, this.backStepsToMain);
              });
            }
          }, (c: MediaCell) => String(c.messageId));
        }
        .columnsTemplate('1fr 1fr 1fr')
        .columnsGap(4)
        .rowsGap(4)
        .padding(8)
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'));
  }
}
