
import {
  ensureFavoritesLoaded,
  getFavoritesSnapshot,
  removeFavoriteByLocalId,
  removeFavoriteByLocalIds,
  type FavoriteRecord
} from '../../core/common/store/FavoriteLocalStore';
import { getContentPreview } from '../../core/common/constants/MessageConstants';
import { MessageType } from '../../core/common/constants/MessageConstants';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import type { Chat } from '../../core/domain/model/Chat';
import { formatHistoryDetailTime } from '../../core/common/util/ChatTimeUtils';
import {
  parseImageThumbUrl,
  parseVideoCoverUrlFromContent
} from '../../core/common/util/ChatMessageMediaParse';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { transformEmojiCodes } from '../../core/common/util/EmojiUtils';

const FAV_CAT_ALL = 0;
const FAV_CAT_TEXT = 1;
const FAV_CAT_IMAGE = 2;
const FAV_CAT_FILE = 3;
const FAV_CAT_VIDEO = 4;
const FAV_CAT_CARD = 5;

function fileNameFromContent(raw: string): string {
  if (!raw || raw.length === 0) {
    return '';
  }
  try {
    const o = JSON.parse(raw) as Record<string, string | undefined>;
    const n = o['name'];
    return n != null ? String(n) : '';
  } catch {
    return '';
  }
}

@Entry
@Component
struct FavoritesPlaceholderPage {
  @State items: FavoriteRecord[] = [];
  @State loading: boolean = true;
  @State searchText: string = '';
  @State category: number = FAV_CAT_ALL;
  @State batchMode: boolean = false;
  @State selectedIds: number[] = [];
  @State chatTitles: Record<string, string> = {};
  @State showBatchConfirm: boolean = false;

  private async refresh(): Promise<void> {
    this.loading = true;
    await ensureFavoritesLoaded();
    this.items = getFavoritesSnapshot();
    try {
      const chats: Chat[] = await chatRepository.getChats();
      const m: Record<string, string> = {};
      for (let i = 0; i < chats.length; i++) {
        const c = chats[i];
        m[c.id] = c.showName;
      }
      this.chatTitles = m;
    } catch {
      this.chatTitles = {};
    }
    this.loading = false;
  }

  aboutToAppear(): void {
    void this.refresh();
  }

  private previewOf(r: FavoriteRecord): string {
    let raw = '';
    if (r.preview.length > 0) {
      raw = r.preview;
    } else {
      raw = getContentPreview(r.sourceMessageType, r.messageContent);
    }
    if (r.sourceMessageType === MessageType.TEXT) {
      return transformEmojiCodes(raw);
    }
    return raw;
  }

  private categoryMatch(r: FavoriteRecord): boolean {
    const t = r.sourceMessageType;
    if (this.category === FAV_CAT_ALL) {
      return true;
    }
    if (this.category === FAV_CAT_TEXT) {
      return t === MessageType.TEXT;
    }
    if (this.category === FAV_CAT_IMAGE) {
      return t === MessageType.IMAGE;
    }
    if (this.category === FAV_CAT_FILE) {
      return t === MessageType.FILE;
    }
    if (this.category === FAV_CAT_VIDEO) {
      return t === MessageType.VIDEO;
    }
    if (this.category === FAV_CAT_CARD) {
      return t === MessageType.USER_CARD || t === MessageType.GROUP_CARD;
    }
    return true;
  }

  private keywordMatch(r: FavoriteRecord): boolean {
    const k = this.searchText.trim().toLowerCase();
    if (k.length === 0) {
      return true;
    }
    return this.previewOf(r).toLowerCase().indexOf(k) >= 0;
  }

  private filteredList(): FavoriteRecord[] {
    const out: FavoriteRecord[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const r = this.items[i];
      if (this.categoryMatch(r) && this.keywordMatch(r)) {
        out.push(r);
      }
    }
    return out;
  }

  private isSelected(id: number): boolean {
    for (let i = 0; i < this.selectedIds.length; i++) {
      if (this.selectedIds[i] === id) {
        return true;
      }
    }
    return false;
  }

  private toggleSelect(id: number): void {
    const next: number[] = [];
    let found = false;
    for (let i = 0; i < this.selectedIds.length; i++) {
      if (this.selectedIds[i] === id) {
        found = true;
      } else {
        next.push(this.selectedIds[i]);
      }
    }
    if (!found) {
      next.push(id);
    }
    this.selectedIds = next;
  }

  @Builder
  CategoryChip(cat: number, label: Resource) {
    Text(label)
      .fontSize(14)
      .fontColor(this.category === cat ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
      .fontWeight(this.category === cat ? FontWeight.Medium : FontWeight.Normal)
      .padding({
        left: BoxImDimens.Spacing.md,
        right: BoxImDimens.Spacing.md,
        top: BoxImDimens.Spacing.xs,
        bottom: BoxImDimens.Spacing.xs
      })
      .backgroundColor(this.category === cat ? $r('app.color.background_white') : $r('app.color.background_default'))
      .borderRadius(BoxImDimens.Radius.lg)
      .margin({ right: BoxImDimens.Spacing.sm })
      .onClick(() => {
        this.category = cat;
      });
  }

  build() {
    Stack() {
      Column() {
        SubPageNavBar({
          titleRes: $r('app.string.mine_favorites'),
          onBack: () => {
            this.getUIContext().getRouter().back();
          }
        });

        Row() {
          Blank().layoutWeight(1);
          if (this.batchMode) {
            if (this.selectedIds.length > 0) {
              Text($r('app.string.favorite_remove_label'))
                .fontSize(16)
                .fontColor($r('app.color.button_danger'))
                .padding({ right: 16 })
                .onClick(() => {
                  this.showBatchConfirm = true;
                });
            }
            Text($r('app.string.cancel'))
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .padding({ right: 12 })
              .onClick(() => {
                this.batchMode = false;
                this.selectedIds = [];
              });
          } else {
            Text($r('app.string.edit'))
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .padding({ right: 12 })
              .onClick(() => {
                this.batchMode = true;
                this.selectedIds = [];
              });
          }
        }
        .width('100%')
        .height(40);

        TextInput({ text: this.searchText, placeholder: $r('app.string.favorite_center_search_placeholder') })
          .width('100%')
          .height(40)
          .margin({
            left: BoxImDimens.Spacing.lg,
            right: BoxImDimens.Spacing.lg,
            top: BoxImDimens.Spacing.xs,
            bottom: BoxImDimens.Spacing.xs
          })
          .onChange((v: string) => {
            this.searchText = v;
          });

        Scroll() {
          Row() {
            this.CategoryChip(FAV_CAT_ALL, $r('app.string.favorite_type_all'));
            this.CategoryChip(FAV_CAT_TEXT, $r('app.string.favorite_type_text'));
            this.CategoryChip(FAV_CAT_IMAGE, $r('app.string.favorite_type_image'));
            this.CategoryChip(FAV_CAT_FILE, $r('app.string.favorite_type_file'));
            this.CategoryChip(FAV_CAT_VIDEO, $r('app.string.favorite_type_video'));
            this.CategoryChip(FAV_CAT_CARD, $r('app.string.favorite_type_businessCard'));
          }
          .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg });
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .height(44);

        if (this.loading) {
          LoadingProgress()
            .width(36)
            .height(36)
            .margin({ top: 40 });
        } else if (this.filteredList().length === 0) {
          Column() {
            Text($r('app.string.favorite_center_empty_emoji'))
              .fontSize(32)
              .margin({ bottom: 8 });
            Text($r('app.string.favorite_center_empty_title'))
              .fontSize(16)
              .fontColor($r('app.color.text_primary'));
            Text($r('app.string.favorite_center_empty_content'))
              .fontSize(14)
              .fontColor($r('app.color.text_tertiary'))
              .margin({ top: 8 })
              .padding({ left: 32, right: 32 })
              .textAlign(TextAlign.Center);
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center);
        } else {
          List() {
            ForEach(this.filteredList(), (r: FavoriteRecord) => {
              ListItem() {
                Column() {
                  Row() {
                    if (this.batchMode) {
                      SymbolGlyph(
                        this.isSelected(r.localId)
                          ? $r('sys.symbol.checkmark_circle_fill')
                          : $r('sys.symbol.circle')
                      )
                        .fontSize(24)
                        .fontColor([
                          this.isSelected(r.localId)
                            ? $r('app.color.tab_selected')
                            : $r('app.color.text_tertiary')
                        ])
                        .margin({ right: 8 });
                    }
                    Column() {
                      Text(this.chatTitles[r.chatId] != null && this.chatTitles[r.chatId].length > 0
                        ? this.chatTitles[r.chatId]
                        : r.chatId)
                        .fontSize(13)
                        .fontColor($r('app.color.text_primary'))
                        .fontWeight(FontWeight.Medium)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis });
                      Text(formatHistoryDetailTime(r.createdAt))
                        .fontSize(11)
                        .fontColor($r('app.color.text_tertiary'))
                        .margin({ top: 2 });
                      if (r.sourceMessageType === MessageType.IMAGE) {
                        Image(parseImageThumbUrl(r.messageContent))
                          .width('100%')
                          .height(72)
                          .objectFit(ImageFit.Cover)
                          .borderRadius(BoxImDimens.Radius.sm)
                          .margin({ top: 6 });
                      } else if (r.sourceMessageType === MessageType.VIDEO) {
                        Image(parseVideoCoverUrlFromContent(r.messageContent))
                          .width('100%')
                          .height(72)
                          .objectFit(ImageFit.Cover)
                          .borderRadius(BoxImDimens.Radius.sm)
                          .margin({ top: 6 });
                      } else if (r.sourceMessageType === MessageType.FILE) {
                        Text(fileNameFromContent(r.messageContent).length > 0
                          ? fileNameFromContent(r.messageContent)
                          : this.previewOf(r))
                          .fontSize(14)
                          .fontColor($r('app.color.text_primary'))
                          .maxLines(2)
                          .margin({ top: 6 });
                      } else {
                        Text(this.previewOf(r))
                          .fontSize(14)
                          .fontColor($r('app.color.text_primary'))
                          .maxLines(2)
                          .margin({ top: 6 });
                      }
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start);
                    if (!this.batchMode) {
                      Column() {
                        SymbolGlyph($r('sys.symbol.star_fill'))
                          .fontSize(22)
                          .fontColor([$r('app.color.tab_selected')])
                          .onClick(() => {
                            void removeFavoriteByLocalId(r.localId).then(() => this.refresh());
                          });
                      }
                      .alignItems(HorizontalAlign.End);
                    }
                  }
                  .width('100%')
                  .alignItems(VerticalAlign.Top);
                }
                .width('100%')
                .padding(BoxImDimens.Spacing.md)
                .backgroundColor($r('app.color.background_white'))
                .borderRadius(BoxImDimens.Radius.lg)
                .onClick(() => {
                  if (this.batchMode) {
                    this.toggleSelect(r.localId);
                  } else {
                    GlobalStateManager.emitOpenChatRequest({
                      chatId: r.chatId,
                      messageId: r.messageId > 0 ? r.messageId : 0
                    });
                    this.getUIContext().getRouter().back();
                  }
                });
              }
              .margin({
                left: BoxImDimens.Spacing.lg,
                right: BoxImDimens.Spacing.lg,
                bottom: BoxImDimens.Spacing.sm
              });
            }, (r: FavoriteRecord) => String(r.localId));
          }
          .layoutWeight(1)
          .width('100%');
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.background_default'));

      if (this.showBatchConfirm) {
        Column() {
          Column() {
            Text($r('app.string.favorite_remove_label'))
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .margin({ bottom: 12 });
            Text($r('app.string.favorite_remove_confirm_content'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .margin({ bottom: 20 });
            Row() {
              Button($r('app.string.cancel'))
                .layoutWeight(1)
                .margin({ right: 8 })
                .onClick(() => {
                  this.showBatchConfirm = false;
                });
              Button($r('app.string.confirm'))
                .layoutWeight(1)
                .fontColor($r('app.color.badge_text'))
                .backgroundColor($r('app.color.tab_selected'))
                .onClick(() => {
                  this.showBatchConfirm = false;
                  const ids = this.selectedIds.slice();
                  void removeFavoriteByLocalIds(ids).then(() => {
                    this.selectedIds = [];
                    this.batchMode = false;
                    void this.refresh();
                  });
                });
            }
            .width('100%');
          }
          .width('86%')
          .padding(20)
          .backgroundColor($r('app.color.start_window_background'))
          .borderRadius(12);
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.overlay_scrim'))
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
      }
    }
    .width('100%')
    .height('100%');
  }
}
