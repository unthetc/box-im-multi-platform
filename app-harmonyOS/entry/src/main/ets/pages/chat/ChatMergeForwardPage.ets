
import { MessageType, getContentPreview } from '../../core/common/constants/MessageConstants';
import { formatChatListTime } from '../../core/common/util/ChatTimeUtils';
import {
  parseImagePreviewUrl,
  parseImageThumbUrl,
  parseVideoCoverUrlFromContent,
  parseVideoPlayUrl,
  parseVoiceDurationSec,
  parseVoiceUrlFromContent
} from '../../core/common/util/ChatMessageMediaParse';
import { ensureRemoteMediaCached } from '../../core/common/cache/MediaDownloadCache';
import { playVoiceFromPath, stopVoicePlayback, setPlayStateCallback, getPlayingMessageId } from '../../core/common/media/VoicePlayback';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { Routes } from '../../core/navigation/Routes';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

interface MergeInnerMessage {
  id?: number;
  sendId?: number;
  type?: number;
  sendNickName?: string;
  sendHeadImage?: string;
  content?: string;
  sendTime?: number;
}

interface MergePayload {
  title?: string;
  messages?: MergeInnerMessage[];
  chatType?: string;
}

interface IResourceManager {
  getStringSync(resId: number): string;
}

interface ICtxRm {
  resourceManager?: IResourceManager;
}

@Entry
@Component
struct ChatMergeForwardPage {
  @State countSubtitle: string = '';
  @State items: MergeInnerMessage[] = [];
  @State navTitle: string = '';
  @State playingMsgId: number = 0;

  aboutToAppear(): void {
    let rm: IResourceManager | null = null;
    const host = this.getUIContext().getHostContext() as ICtxRm | null;
    if (host != null && host.resourceManager != null) {
      rm = host.resourceManager;
    }
    const params = this.getUIContext().getRouter().getParams() as Record<string, Object> | undefined;
    let enc = '';
    if (params != null && params['mergeData'] != null) {
      const v = params['mergeData'];
      enc = typeof v === 'string' ? v : String(v);
    }
    if (enc.length === 0) {
      return;
    }
    try {
      const raw = decodeURIComponent(enc);
      const data = JSON.parse(raw) as MergePayload;
      const titleRaw = (data.title ?? '').trim();
      this.navTitle = titleRaw.length > 0 ? titleRaw : '';
      const list = data.messages ?? [];
      this.items = list;
      const n = list.length;
      if (rm != null) {
        const a = rm.getStringSync($r('app.string.merge_message_count_a').id);
        const b = rm.getStringSync($r('app.string.merge_message_count_b').id);
        this.countSubtitle = `${a}${n}${b}`;
      } else {
        this.countSubtitle = String(n);
      }
    } catch {
      this.items = [];
      this.navTitle = '';
    }
    setPlayStateCallback((msgId: number, playing: boolean) => {
      this.playingMsgId = playing ? msgId : 0;
    });
    this.playingMsgId = getPlayingMessageId();
  }

  aboutToDisappear(): void {
    setPlayStateCallback(null);
    void stopVoicePlayback();
  }

  private linePreview(m: MergeInnerMessage): string {
    const t = (m.type as number) ?? MessageType.TEXT;
    const c = m.content ?? '';
    if (t === MessageType.TEXT) {
      return c;
    }
    return getContentPreview(t, c);
  }

  private currentUid(): number {
    return TokenManager.getUserId();
  }

  private isSelfRow(m: MergeInnerMessage): boolean {
    const sid = m.sendId ?? 0;
    return sid > 0 && sid === this.currentUid();
  }

  
  private mergeVoicePlayKey(m: MergeInnerMessage, rowIdx: number): number {
    const base = (m.id != null && m.id > 0) ? m.id : (m.sendTime ?? rowIdx);
    return 1000000 * rowIdx + (Math.abs(base) % 1000000);
  }

  private openImagePreview(url: string): void {
    if (url.length === 0) {
      return;
    }
    try {
      this.getUIContext().getRouter().pushUrl({
        url: Routes.IMAGE_PREVIEW,
        params: { url: encodeURIComponent(url) }
      });
    } catch {
    }
  }

  private openVideoPlayer(url: string): void {
    if (url.length === 0) {
      return;
    }
    try {
      this.getUIContext().getRouter().pushUrl({
        url: Routes.VIDEO_PLAYER,
        params: { url: encodeURIComponent(url) }
      });
    } catch {
    }
  }

  private async onVideoRowClick(m: MergeInnerMessage): Promise<void> {
    const u = parseVideoPlayUrl(m.content ?? '');
    if (u.length === 0) {
      return;
    }
    const local = await ensureRemoteMediaCached(u, 'video', 'mp4');
    if (local == null) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_download_failed') });
      } catch {
      }
      return;
    }
    const src = local.startsWith('file://') ? local : `file://${local}`;
    this.openVideoPlayer(src);
  }

  private async onVoiceRowClick(m: MergeInnerMessage, rowIdx: number): Promise<void> {
    const u = parseVoiceUrlFromContent(m.content ?? '');
    if (u.length === 0) {
      return;
    }
    const mid = this.mergeVoicePlayKey(m, rowIdx);
    if (this.playingMsgId === mid) {
      await stopVoicePlayback();
      return;
    }
    let local = await ensureRemoteMediaCached(u, 'voice', 'aac');
    if (local == null) {
      local = await ensureRemoteMediaCached(u, 'voice', 'mp3');
    }
    if (local == null) {
      local = await ensureRemoteMediaCached(u, 'voice', 'm4a');
    }
    if (local == null) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_download_failed') });
      } catch {
      }
      return;
    }
    try {
      await playVoiceFromPath(local, mid);
    } catch {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_play_failed') });
      } catch {
      }
    }
  }

  @Builder
  MergeItemBody(m: MergeInnerMessage, rowIdx: number) {
    if (((m.type as number) ?? MessageType.TEXT) === MessageType.TEXT) {
      Text(this.linePreview(m))
        .fontSize(BoxImDimens.TextSize.sm)
        .fontColor($r('app.color.text_primary'))
        .maxLines(12)
        .textOverflow({ overflow: TextOverflow.Ellipsis });
    } else if (((m.type as number) ?? MessageType.TEXT) === MessageType.IMAGE) {
      if (parseImageThumbUrl(m.content ?? '').length > 0) {
        Image(parseImageThumbUrl(m.content ?? ''))
          .width(160)
          .height(160)
          .objectFit(ImageFit.Cover)
          .borderRadius(BoxImDimens.Radius.md)
          .onClick(() => {
            const pu = parseImagePreviewUrl(m.content ?? '');
            const openUrl = pu.length > 0 ? pu : parseImageThumbUrl(m.content ?? '');
            this.openImagePreview(openUrl);
          });
      } else {
        Text(this.linePreview(m))
          .fontSize(BoxImDimens.TextSize.sm)
          .fontColor($r('app.color.text_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
      }
    } else if (((m.type as number) ?? MessageType.TEXT) === MessageType.VIDEO) {
      if (parseVideoCoverUrlFromContent(m.content ?? '').length > 0) {
        Stack({ alignContent: Alignment.Center }) {
          Image(parseVideoCoverUrlFromContent(m.content ?? ''))
            .width(200)
            .height(140)
            .objectFit(ImageFit.Cover)
            .borderRadius(BoxImDimens.Radius.md);
          SymbolGlyph($r('sys.symbol.play_circle_fill'))
            .fontSize(40)
            .fontColor([Color.White]);
        }
        .width(200)
        .height(140)
        .onClick(() => {
          void this.onVideoRowClick(m);
        });
      } else {
        Text(this.linePreview(m))
          .fontSize(BoxImDimens.TextSize.sm)
          .fontColor($r('app.color.text_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
      }
    } else if (((m.type as number) ?? MessageType.TEXT) === MessageType.AUDIO) {
      Row({ space: 8 }) {
        SymbolGlyph(this.playingMsgId === this.mergeVoicePlayKey(m, rowIdx) ? $r('sys.symbol.pause') :
          $r('sys.symbol.play'))
          .fontSize(14)
          .fontColor([$r('app.color.tab_selected')]);
        Text(`${parseVoiceDurationSec(m.content ?? '') > 0 ? parseVoiceDurationSec(m.content ?? '') : 0}"`)
          .fontSize(14)
          .fontColor($r('app.color.text_primary'));
      }
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        void this.onVoiceRowClick(m, rowIdx);
      });
    } else {
      Text(this.linePreview(m))
        .fontSize(BoxImDimens.TextSize.sm)
        .fontColor($r('app.color.text_primary'))
        .maxLines(4)
        .textOverflow({ overflow: TextOverflow.Ellipsis });
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleOverride: this.navTitle,
        titleRes: $r('app.string.merge_forward'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Row() {
        Text(this.countSubtitle)
          .fontSize(BoxImDimens.TextSize.xs)
          .fontColor($r('app.color.text_tertiary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1);
      }
      .width('100%')
      .padding({
        left: BoxImDimens.Spacing.md,
        right: BoxImDimens.Spacing.md,
        top: BoxImDimens.Spacing.sm,
        bottom: BoxImDimens.Spacing.sm
      });

      List() {
        ForEach(this.items, (m: MergeInnerMessage, idx: number) => {
          ListItem() {
            Row() {
              AvatarImage({
                url: (m.sendHeadImage != null && m.sendHeadImage.length > 0) ? m.sendHeadImage : null,
                name: m.sendNickName ?? '',
                avatarSize: 40
              });

              Column() {
                Row() {
                  Text((m.sendNickName ?? '').length > 0 ? (m.sendNickName ?? '') : String(m.sendId ?? ''))
                    .fontSize(BoxImDimens.TextSize.xs)
                    .fontColor($r('app.color.text_tertiary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1);
                  Text(m.sendTime != null && m.sendTime > 0 ? formatChatListTime(m.sendTime) : '')
                    .fontSize(BoxImDimens.TextSize.xs)
                    .fontColor($r('app.color.text_tertiary'))
                    .maxLines(1);
                }
                .width('100%');

                Column() {
                  this.MergeItemBody(m, idx);
                }
                .width('100%')
                .margin({ top: BoxImDimens.Spacing.xs })
                .alignItems(this.isSelfRow(m) ? HorizontalAlign.End : HorizontalAlign.Start);
              }
              .layoutWeight(1)
              .margin({ left: BoxImDimens.Spacing.md })
              .alignItems(HorizontalAlign.Start);
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
            .padding({
              left: BoxImDimens.Spacing.md,
              right: BoxImDimens.Spacing.md,
              top: BoxImDimens.Spacing.sm,
              bottom: BoxImDimens.Spacing.sm
            });
          }
        }, (_m: MergeInnerMessage, idx: number) => `mf_${idx}`);
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor($r('app.color.background_white'));
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_white'));
  }
}
