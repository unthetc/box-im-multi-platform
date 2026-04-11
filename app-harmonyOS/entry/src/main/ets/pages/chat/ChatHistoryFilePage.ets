
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import type { Message } from '../../core/domain/model/Message';
import { MessageType } from '../../core/common/constants/MessageConstants';
import { CHAT_MESSAGE_PAGE_SIZE } from '../../core/common/constants/ChatPagingConstants';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import {
  exitHistoryStackOpenChatAtMessage,
  parseBackStepsToMainParam
} from './ChatNavigationPending';
import { formatHistoryDetailTime } from '../../core/common/util/ChatTimeUtils';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

interface FileRow {
  messageId: number;
  name: string;
  sendTime: number;
}

function parseFileName(content: string): string {
  if (!content || content.length === 0) {
    return '';
  }
  try {
    const o = JSON.parse(content) as Record<string, string | undefined>;
    const n = o['name'];
    return n != null ? String(n) : '';
  } catch {
    return '';
  }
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
struct ChatHistoryFilePage {
  @State chatId: string = '';
  @State loading: boolean = true;
  @State searchText: string = '';
  @State rows: FileRow[] = [];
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
      const out: FileRow[] = [];
      for (let i = 0; i < all.length; i++) {
        const m = all[i];
        if (m.type === MessageType.FILE && m.id > 0) {
          const nm = parseFileName(m.content ?? '');
          out.push({
            messageId: m.id,
            name: nm.length > 0 ? nm : '文件',
            sendTime: m.sendTime
          });
        }
      }
      out.sort((a: FileRow, b: FileRow) => b.sendTime - a.sendTime);
      this.rows = out;
    } finally {
      this.loading = false;
    }
  }

  private filteredRows(): FileRow[] {
    const k = this.searchText.trim().toLowerCase();
    if (k.length === 0) {
      return this.rows;
    }
    const out: FileRow[] = [];
    for (let i = 0; i < this.rows.length; i++) {
      if (this.rows[i].name.toLowerCase().indexOf(k) >= 0) {
        out.push(this.rows[i]);
      }
    }
    return out;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.chat_history_file'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });
      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(18)
          .fontColor([$r('app.color.text_tertiary')])
          .margin({ left: 12 });
        TextInput({ text: this.searchText, placeholder: $r('app.string.search_chat_history') })
          .layoutWeight(1)
          .fontSize(14)
          .padding({ left: 8, right: 8 })
          .onChange((v: string) => {
            this.searchText = v;
          });
        if (this.searchText.length > 0) {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(18)
            .fontColor([$r('app.color.text_tertiary')])
            .margin({ right: 8 })
            .onClick(() => {
              this.searchText = '';
            });
        }
      }
      .width('100%')
      .height(36)
      .margin({ left: BoxImDimens.Spacing.md, right: BoxImDimens.Spacing.md, top: BoxImDimens.Spacing.sm })
      .borderRadius(18)
      .backgroundColor($r('app.color.background_white'));

      if (this.loading) {
        LoadingProgress().width(32).height(32).margin({ top: 40 });
      } else if (this.filteredRows().length === 0) {
        Text($r('app.string.no_message'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .margin({ top: 40 });
      } else {
        List() {
          ForEach(this.filteredRows(), (r: FileRow) => {
            ListItem() {
              Row() {
                SymbolGlyph($r('sys.symbol.doc'))
                  .fontSize(22)
                  .fontColor([$r('app.color.text_secondary')])
                  .margin({ right: BoxImDimens.Spacing.md });
                Column() {
                  Text(r.name)
                    .fontSize(16)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(2);
                  Text(formatHistoryDetailTime(r.sendTime))
                    .fontSize(12)
                    .fontColor($r('app.color.text_tertiary'))
                    .margin({ top: 4 });
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start);
              }
              .width('100%')
              .padding(BoxImDimens.Spacing.md)
              .onClick(() => {
                exitHistoryStackOpenChatAtMessage((): void => {
                  this.getUIContext().getRouter().back();
                }, this.chatId, r.messageId, this.backStepsToMain);
              });
            }
          }, (r: FileRow) => String(r.messageId));
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'));
  }
}
