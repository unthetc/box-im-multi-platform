
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import type { Chat } from '../../core/domain/model/Chat';
import type { Message } from '../../core/domain/model/Message';
import { MessageType } from '../../core/common/constants/MessageConstants';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct ContactSelectorPage {
  @State chats: Chat[] = [];
  @State selectedChatId: string = '';
  @State loading: boolean = true;
  private forwardType: number = MessageType.TEXT;
  private forwardContent: string = '';
  private fromMultiSelect: boolean = false;
  private sourceChatId: string = '';
  private forwardMessageIds: number[] = [];
  private forwardMessages: Message[] = [];

  aboutToAppear(): void {
    const params = this.getUIContext().getRouter().getParams() as Record<string, string | Object> | undefined;
    if (params != null) {
      const ft = params['forwardType'] as string;
      const fc = params['forwardContent'] as string;
      const fb = params['forwardBatch'] as string;
      
      this.fromMultiSelect = fb === '1';
      const srcChatId = params['sourceChatId'] as string;
      const idsRaw = params['forwardMessageIds'] as string;
      this.sourceChatId = srcChatId != null ? srcChatId : '';
      if (ft != null && ft.length > 0) {
        const parsed = parseInt(ft, 10);
        if (!isNaN(parsed)) {
          this.forwardType = parsed;
        }
      }
      if (fc != null && fc.length > 0) {
        try {
          this.forwardContent = decodeURIComponent(fc);
        } catch {
          this.forwardContent = fc;
        }
      }
      if (idsRaw != null && idsRaw.length > 0) {
        const parts = idsRaw.split(',');
        const ids: number[] = [];
        for (let i = 0; i < parts.length; i++) {
          const n = parseInt(parts[i], 10);
          if (!isNaN(n) && n > 0) ids.push(n);
        }
        this.forwardMessageIds = ids;
      }
    }
    void this.loadChats();
  }

  private async loadChats(): Promise<void> {
    this.loading = true;
    this.chats = await chatRepository.getChats();
    await this.resolveForwardMessagesIfNeeded();
    this.loading = false;
  }

  private async resolveForwardMessagesIfNeeded(): Promise<void> {
    if (this.sourceChatId.length === 0 || this.forwardMessageIds.length === 0) {
      this.forwardMessages = [];
      return;
    }
    const list = await chatRepository.getMessages(this.sourceChatId);
    const picked: Message[] = [];
    for (let i = 0; i < this.forwardMessageIds.length; i++) {
      const id = this.forwardMessageIds[i];
      const m = list.find(x => x.id === id);
      if (m != null) picked.push(m);
    }
    this.forwardMessages = picked;
  }

  private buildSourceMessage(): Message {
    return {
      id: 0,
      chatId: '',
      sendId: 0,
      type: this.forwardType,
      content: this.forwardContent,
      sendTime: 0,
      status: 0,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
  }

  private async forwardToChat(c: Chat): Promise<void> {
    if (this.forwardMessages.length > 0) {
      for (let i = 0; i < this.forwardMessages.length; i++) {
        await chatRepository.forwardMessage(c, this.forwardMessages[i]);
      }
    } else {
      const src = this.buildSourceMessage();
      await chatRepository.forwardMessage(c, src);
    }
  }

  private isChatSelected(id: string): boolean {
    return this.selectedChatId === id;
  }

  private async onPickChat(c: Chat): Promise<void> {
    if (this.fromMultiSelect) {
      this.selectedChatId = c.id;
      return;
    }
    await this.forwardToChat(c);
    this.getUIContext().getRouter().back();
  }

  private async onSendSelected(): Promise<void> {
    const id = this.selectedChatId;
    if (id.length === 0) return;
    for (let i = 0; i < this.chats.length; i++) {
      const c = this.chats[i];
      if (c.id === id) {
        await this.forwardToChat(c);
        break;
      }
    }
    this.getUIContext().getRouter().back();
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.forward_pick_chat'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading'))
          .padding(16);
      } else {
        List() {
          ForEach(this.chats, (c: Chat) => {
            ListItem() {
              Row() {
                AvatarImage({ url: c.headImage, avatarSize: BoxImDimens.Avatar.sm })
                  .margin({ right: BoxImDimens.Spacing.sm });
                Text(c.showName)
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1);
                if (this.isChatSelected(c.id)) {
                  SymbolGlyph($r('sys.symbol.checkmark'))
                    .fontSize(18)
                    .fontColor([$r('app.color.tab_selected')]);
                }
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .onClick(() => {
                void this.onPickChat(c);
              });
            }
          }, (c: Chat) => c.id);
        }
        .layoutWeight(1)
        .width('100%');

        Button($r('app.string.send'))
          .enabled(this.selectedChatId.length > 0)
          .width('90%')
          .margin(12)
          .onClick(() => {
            void this.onSendSelected();
          });
      }
    }
    .width('100%')
    .height('100%');
  }
}
