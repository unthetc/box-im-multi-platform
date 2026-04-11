
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import type { Message } from '../../core/domain/model/Message';
import { getContentPreview } from '../../core/common/constants/MessageConstants';
import {
  exitHistoryStackOpenChatAtMessage,
  parseBackStepsToMainParam
} from './ChatNavigationPending';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import type { Chat } from '../../core/domain/model/Chat';
import { ChatType } from '../../core/domain/model/Chat';
import type { GroupMember } from '../../core/domain/model/Group';
import { groupRepository } from '../../feature/group/data/repository/GroupRepositoryImpl';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { formatHistoryDetailTime } from '../../core/common/util/ChatTimeUtils';
import { transformEmojiCodes } from '../../core/common/util/EmojiUtils';
import { Routes } from '../../core/navigation/Routes';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Entry
@Component
struct ChatHistoryPage {
  @State keyword: string = '';
  @State chatId: string = '';
  @State peerChat: Chat | null = null;
  @State groupMembers: GroupMember[] = [];
  @State searchHits: Message[] = [];
  @State searchBusy: boolean = false;
  @State ready: boolean = false;
  private searchDebounceTimerId: number = -1;
  private resManager: IResourceManager | null = null;
  
  private backStepsToMain: number = 1;

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  aboutToAppear(): void {
    const host = this.getUIContext().getHostContext();
    if (host) {
      const withRm = host as IContextWithResourceManager;
      this.resManager = withRm.resourceManager ?? null;
    }
    const params = this.getUIContext().getRouter().getParams() as Record<string, string | Object> | undefined;
    const cid = params != null ? (params['chatId'] as string) : '';
    this.chatId = cid != null ? cid : '';
    this.backStepsToMain = parseBackStepsToMainParam(params != null ? params['backStepsToMain'] : undefined);
    if (this.chatId.length > 0) {
      void chatRepository.getChat(this.chatId).then((c: Chat | null) => {
        if (c != null) {
          this.peerChat = c;
          if (c.type === ChatType.GROUP) {
            void groupRepository.getGroupMembers(c.targetId).then((mems: GroupMember[]) => {
              this.groupMembers = mems;
            });
          }
        }
        this.ready = true;
      });
    } else {
      this.ready = true;
    }
  }

  aboutToDisappear(): void {
    if (this.searchDebounceTimerId >= 0) {
      clearTimeout(this.searchDebounceTimerId);
      this.searchDebounceTimerId = -1;
    }
  }

  private scheduleHistorySearch(): void {
    if (this.searchDebounceTimerId >= 0) {
      clearTimeout(this.searchDebounceTimerId);
      this.searchDebounceTimerId = -1;
    }
    const k = this.keyword.trim();
    if (k.length === 0) {
      this.searchHits = [];
      this.searchBusy = false;
      return;
    }
    this.searchBusy = true;
    const tid = setTimeout((): void => {
      this.searchDebounceTimerId = -1;
      void this.runHistoryKeywordSearch(k);
    }, 280);
    this.searchDebounceTimerId = typeof tid === 'number' ? tid : -1;
  }

  private async runHistoryKeywordSearch(k: string): Promise<void> {
    if (this.chatId.length === 0) {
      this.searchBusy = false;
      return;
    }
    try {
      const list = await chatRepository.searchMessagesInChat(this.chatId, k, 50);
      if (this.keyword.trim() !== k) {
        return;
      }
      this.searchHits = list;
    } finally {
      if (this.keyword.trim() === k) {
        this.searchBusy = false;
      }
    }
  }

  private isSearchMode(): boolean {
    return this.keyword.trim().length > 0;
  }

  private onPickMessage(m: Message): void {
    const mid = m.id > 0 ? m.id : 0;
    exitHistoryStackOpenChatAtMessage((): void => {
      this.getUIContext().getRouter().back();
    }, this.chatId, mid, this.backStepsToMain);
  }

  private historySenderShowName(m: Message): string {
    if (m.selfSend) {
      return TokenManager.getNickName();
    }
    if (this.peerChat != null && this.peerChat.type === ChatType.GROUP) {
      for (let i = 0; i < this.groupMembers.length; i++) {
        const gm = this.groupMembers[i];
        if (gm.userId === m.sendId) {
          if (gm.remarkNickName != null && gm.remarkNickName.trim().length > 0) {
            return gm.remarkNickName;
          }
          return gm.nickName;
        }
      }
      return '';
    }
    if (this.peerChat != null) {
      return this.peerChat.showName;
    }
    const sn = m.senderName;
    return sn != null ? sn : '';
  }

  private historySenderHeadImage(m: Message): string | null {
    if (m.selfSend) {
      const t = TokenManager.getHeadImageThumb();
      return t.length > 0 ? t : null;
    }
    if (this.peerChat != null && this.peerChat.type === ChatType.GROUP) {
      for (let j = 0; j < this.groupMembers.length; j++) {
        const gm = this.groupMembers[j];
        if (gm.userId === m.sendId) {
          return gm.headImage;
        }
      }
      return null;
    }
    if (this.peerChat != null && this.peerChat.headImage != null && this.peerChat.headImage.length > 0) {
      return this.peerChat.headImage;
    }
    const sa = m.senderAvatar;
    if (sa != null && sa.length > 0) {
      return sa;
    }
    return null;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.chat_history_title'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(18)
          .fontColor([$r('app.color.text_tertiary')])
          .margin({ left: 12 });
        TextInput({ text: this.keyword, placeholder: $r('app.string.search_chat_history') })
          .layoutWeight(1)
          .fontSize(14)
          .padding({ left: 8, right: 8 })
          .onChange((v: string) => {
            this.keyword = v;
            this.scheduleHistorySearch();
          });
        if (this.keyword.length > 0) {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(18)
            .fontColor([$r('app.color.text_tertiary')])
            .margin({ right: 8 })
            .onClick(() => {
              this.keyword = '';
              this.searchHits = [];
              this.searchBusy = false;
            });
        }
      }
      .width('100%')
      .height(36)
      .margin({ left: BoxImDimens.Spacing.md, right: BoxImDimens.Spacing.md, top: BoxImDimens.Spacing.sm })
      .borderRadius(18)
      .backgroundColor($r('app.color.background_white'));

      if (!this.isSearchMode()) {
        Column() {
          Text($r('app.string.search_chat_content'))
            .fontSize(BoxImDimens.TextSize.sm)
            .fontColor($r('app.color.text_tertiary'))
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ top: 50, bottom: BoxImDimens.Spacing.lg });
          Row() {
            Column() {
              SymbolGlyph($r('sys.symbol.doc'))
                .fontSize(25)
                .fontColor([$r('app.color.text_secondary')]);
              Text($r('app.string.chat_history_file'))
                .fontSize(BoxImDimens.TextSize.xs)
                .fontColor($r('app.color.text_secondary'))
                .margin({ top: 3 });
            }
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({
                url: Routes.CHAT_HISTORY_FILE,
                params: {
                  chatId: this.chatId,
                  backStepsToMain: String(this.backStepsToMain + 1)
                }
              });
            });
            Column() {
              SymbolGlyph($r('sys.symbol.picture'))
                .fontSize(25)
                .fontColor([$r('app.color.text_secondary')]);
              Text($r('app.string.chat_history_image_video'))
                .fontSize(BoxImDimens.TextSize.xs)
                .fontColor($r('app.color.text_secondary'))
                .margin({ top: 3 });
            }
            .margin({ left: 40 })
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({
                url: Routes.CHAT_HISTORY_IMAGE,
                params: {
                  chatId: this.chatId,
                  backStepsToMain: String(this.backStepsToMain + 1)
                }
              });
            });
          }
          .width('100%')
          .justifyContent(FlexAlign.Center);
        }
        .width('100%')
        .layoutWeight(1);
      } else if (!this.ready) {
        Text($r('app.string.loading'))
          .padding(16);
      } else if (this.searchBusy) {
        Text($r('app.string.loading'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(16)
          .layoutWeight(1);
      } else if (this.searchHits.length === 0) {
        Text(this.getStr($r('app.string.search_no_result')).replace('%s', this.keyword.trim()))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .padding(24);
      } else {
        List() {
          ForEach(this.searchHits, (m: Message) => {
            ListItem() {
              Row() {
                AvatarImage({
                  url: this.historySenderHeadImage(m),
                  name: this.historySenderShowName(m),
                  avatarSize: BoxImDimens.Avatar.md
                })
                  .margin({ right: BoxImDimens.Spacing.md });
                Column() {
                  Row() {
                    Text(this.historySenderShowName(m))
                      .fontSize(BoxImDimens.TextSize.xs)
                      .fontColor($r('app.color.text_tertiary'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1);
                    Text(formatHistoryDetailTime(m.sendTime))
                      .fontSize(BoxImDimens.TextSize.xs)
                      .fontColor($r('app.color.text_tertiary'));
                  }
                  .width('100%');
                  Text(transformEmojiCodes(getContentPreview(m.type, m.content ?? '')))
                    .fontSize(BoxImDimens.TextSize.sm)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ top: BoxImDimens.Spacing.xs });
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start);
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
              .padding({
                left: BoxImDimens.Spacing.md,
                right: BoxImDimens.Spacing.md,
                top: BoxImDimens.Spacing.sm,
                bottom: BoxImDimens.Spacing.sm
              })
              .backgroundColor($r('app.color.background_white'))
              .onClick(() => {
                this.onPickMessage(m);
              });
            }
          }, (m: Message) => `${m.id}_${m.sendTime}_${m.tmpId ?? ''}`);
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
