import React from 'react';
import { Pressable, Text, TouchableOpacity, View } from 'react-native';
import type { Message } from '../../types';
import { MESSAGE_TYPE } from '../../constants/enums';
import type { MessageRenderModel } from '../domain/messageRenderModel';
import { Avatar } from '../../components/common/Avatar';
import { IconFont, IconFontFallback } from '../../components/common/IconFont';
import { colors } from '../../theme/colors';
import { resolveAvatarUrl } from '../../utils';
import { Toast } from '../../components/common/Toast';
import { EmojiText } from '../../components/chat/EmojiText';
import {
  formatKeyedSystemMessage,
  formatMergeForwardTitle,
} from '../domain/i18nKeyedMessage';

const TEXT_COLLAPSE_MIN_CHARS = 120
export interface MessageBodyRenderContext {
  isSelf: boolean;
  chatType?: 'PRIVATE' | 'GROUP' | 'SYSTEM';
  currentUserId?: number;
  memberNameMap?: Record<number, string>;
  t: (k: string, o?: Record<string, unknown>) => string;
function parseAtUserIds(rawAtUserIds: string | null | undefined): number[] {
  if (!rawAtUserIds) return [];
  const raw = rawAtUserIds.trim();
  if (!raw) return [];
  if (raw.startsWith('[') && raw.endsWith(']')) {
    try {
      const list = JSON.parse(raw) as unknown[];
      return list
        .map(v => Number(v))
        .filter(v => Number.isFinite(v) && v !== 0);
    } catch {
      // Fallback to regex parsing below.
    }
  }
  const matched = raw.match(/-?\d+/g) ?? [];
  return matched.map(v => Number(v)).filter(v => Number.isFinite(v) && v !== 0);
}

const renderText: Renderer = (model, context) => {
  const atIds = parseAtUserIds(model.message.atUserIds);
  const hasAtAll = atIds.includes(-1);
  const atNames = atIds
    .filter(id => id > 0)
    .map(id => context.memberNameMap?.[id] ?? `${context.t('common.user')}${id}`);
  const showMe = Boolean(
    !context.isSelf &&
      context.currentUserId &&
      atIds.includes(context.currentUserId),
  );
  const mentionPrefix =
    context.chatType === 'GROUP' && (hasAtAll || atNames.length > 0 || showMe)
      ? `${hasAtAll ? `@${context.t('component.at.all')} ` : ''}${
          showMe ? `@${context.t('common.me')} ` : ''
        }${atNames.map(name => `@${name}`).join(' ')}`.trim() + ' '
      : '';
  const rawContent = model.message.content || '';
  const looksKeyed = rawContent.trim().startsWith('{') && /"key"\s*:/.test(rawContent);
  const content =
    (looksKeyed
      ? formatKeyedSystemMessage(rawContent, context.currentUserId ?? null) || rawContent
      : rawContent) || context.t('chat.message.unsupported');
  const fullPlain = mentionPrefix + content;
  const maxLines = context.textCollapseMaxLines ?? 0;
  const useCollapse =
    maxLines > 0 &&
    context.onToggleTextExpand &&
    fullPlain.length >= TEXT_COLLAPSE_MIN_CHARS;
  const collapsed = useCollapse && !context.isTextExpanded;
  const bubble = (
    <EmojiText
      content={fullPlain}
      style={[
        context.styles.bubbleText,
        context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
      ] as any}
      numberOfLines={collapsed ? maxLines : undefined}
    />
  );
  if (!useCollapse) return bubble;
  return (
    <View>
      {bubble}
      <Pressable onPress={context.onToggleTextExpand} hitSlop={8}>
        <Text style={context.styles.textExpandLink as object}>
          {context.isTextExpanded
            ? context.t('chat.box.collapseText')
            : context.t('chat.box.expandText')}
        </Text>
      </Pressable>
    </View>
  );
};

const renderImage: Renderer = (model, context) => {
  const image = model.decodedContent.image;
  const thumbRaw = image?.thumbUrl ?? image?.originUrl ?? image?.url ?? '';
  const originRaw = image?.originUrl ?? image?.thumbUrl ?? image?.url ?? '';
  const thumbUrl = resolveAvatarUrl(thumbRaw);
  const originUrl = resolveAvatarUrl(originRaw);
  if (!thumbUrl) {
    return (
      <Text
        style={[
          context.styles.bubbleText,
          context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
        ]}
      >
        {context.t('chat.message.image')}
      </Text>
    );
  }

  return (
    <TouchableOpacity
      activeOpacity={0.9}
      onPress={() => originUrl && context.setPreviewImageUrl(originUrl)}
      onLongPress={event =>
        context.onLongPressMessage(model.message, {
          x: event.nativeEvent.pageX,
          y: event.nativeEvent.pageY,
        })
      }
    >
      <context.CachedImage url={thumbUrl} style={context.styles.bubbleImage as object} />
    </TouchableOpacity>
  );
};

const renderFile: Renderer = (model, context) => {
  const file = model.decodedContent.file;
  const fileUrl = file?.url ?? '';
  if (!fileUrl) {
    return (
      <Text
        style={[
          context.styles.bubbleText,
          context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
        ]}
      >
        {context.t('chat.message.file')}
      </Text>
    );
  }

  const fileName = file?.name ?? file?.fileName ?? context.t('common.file');
  const fileSize = Number(file?.size) || 0;
  const disabled = context.downloadingFileUrl === fileUrl;
  return (
    <TouchableOpacity
      style={context.styles.fileBubble as object}
      onPress={async () => {
        if (disabled) return;
        context.setDownloadingFileUrl(fileUrl);
        try {
          const resolvedUrl = resolveAvatarUrl(fileUrl) ?? fileUrl;
          // 先尝试远程预览
          try {
            await context.openUrl(resolvedUrl);
            return;
          } catch {
            // 远程预览失败再走下载本地
          }
          Toast.show(context.t('chat.box.downloading'), { type: 'info' });
          const local = await context.downloadToCache(resolvedUrl, fileName);
          // downloadToCache 失败时会回退返回原 URL，不能当本地文件打开
          if (/^https?:\/\ // i.test) {


            await context.openUrl(local);
            return;
          }
          await context.openLocalFile(local);
        } catch {
          try {
            const resolvedUrl = resolveAvatarUrl(fileUrl) ?? fileUrl;
            await context.openUrl(resolvedUrl);
          } catch {
            // Use unified failed toast below.
          }
          Toast.show(context.t('chat.box.downloadFailed'), { type: 'error' });
        } finally {
          context.setDownloadingFileUrl(null);
        }
      }}
      onLongPress={event =>
        context.onLongPressMessage(model.message, {
          x: event.nativeEvent.pageX,
          y: event.nativeEvent.pageY,
        })
      }
      activeOpacity={0.7}
      disabled={disabled}
    >
      <View style={context.styles.fileRow as object}>
        <IconFontFallback
          name="file"
          size={24}
          color={context.isSelf ? colors.card : colors.text}
        />
        <View style={context.styles.fileInfo as object}>
          <Text
            style={[
              context.styles.fileName,
              context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
            ]}
            numberOfLines={1}
          >
            {fileName}
          </Text>
          <Text
            style={[
              context.styles.fileSize,
              context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
            ]}
          >
            {context.formatFileSize(fileSize)}
          </Text>
        </View>
      </View>
      <Text
        style={[
          context.styles.fileTapHint,
          context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
        ]}
      >
        {context.t('chat.box.tapToDownload')}
      </Text>
    </TouchableOpacity>
  );
};

const renderVideo: Renderer = (model, context) => {
  const video = model.decodedContent.video;
  const coverUrl = resolveAvatarUrl(video?.coverUrl ?? '') ?? '';
  const rawVideoUrl = video?.videoUrl ?? video?.url ?? '';
  const videoUrl = rawVideoUrl ? resolveAvatarUrl(rawVideoUrl) ?? '' : '';
  return (
    <Pressable
      style={context.styles.videoWrap as object}
      onPress={() => {
        if (videoUrl) context.setPreviewVideoUrl(videoUrl);
        else Toast.show(context.t('chat.box.videoUrlInvalid'), { type: 'info' });
      }}
      onLongPress={event =>
        context.onLongPressMessage(model.message, {
          x: event.nativeEvent.pageX,
          y: event.nativeEvent.pageY,
        })
      }
    >
      {coverUrl ? (
        <context.CachedImage url={coverUrl} style={context.styles.videoCover as object} />
      ) : (
        <View style={[context.styles.videoCover, context.styles.videoPlaceholder]}>
          <IconFontFallback name="video" size={48} color={colors.textSecondary} />
        </View>
      )}
      <View style={context.styles.videoPlayIcon as object}>
        <IconFont name="play" size={32} color={colors.card} />
      </View>
      {video?.duration && video.duration > 0 ? (
        <View style={context.styles.videoDuration as object}>
          <Text style={context.styles.videoDurationText as object}>
            {Math.floor(video.duration / 60)}:
            {(video.duration % 60).toString().padStart(2, '0')}
          </Text>
        </View>
      ) : null}
    </Pressable>
  );
};

const renderAudio: Renderer = (model, context) => {
  const audio = model.decodedContent.audio;
  const durationSec = Number(audio?.duration) || 0;
  const audioUrl = audio?.url ?? '';
  const item = model.message;
  const audioKey = (item.tmpId ?? String(item.id ?? '')) + '_' + item.sendTime;
  const isPlaying = context.playingAudioKey === audioKey;
  const bubbleWidth = Math.min(160, Math.max(72, 56 + Math.min(durationSec, 60) * 1.8));
  const onTogglePlay = async () => {
    if (!audioUrl) return;
    if (isPlaying) {
      await context.audioPlayer.stopPlayer();
      context.audioPlayer.removePlayBackListener();
      context.setPlayingAudioKey(null);
      return;
    }
    if (context.playingAudioKey) {
      await context.audioPlayer.stopPlayer();
      context.audioPlayer.removePlayBackListener();
    }
    context.setPlayingAudioKey(audioKey);
    context.audioPlayer.addPlayBackListener(e => {
      if (e.duration > 0 && e.currentPosition >= e.duration - 100) {
        context.setPlayingAudioKey(null);
        context.audioPlayer.removePlayBackListener();
      }
    });
    try {
      const toPlay =
        (await context.getCachedPath(audioUrl)) ||
        (await context.downloadToCache(audioUrl));
      await context.audioPlayer.startPlayer(toPlay);
    } catch {
      context.setPlayingAudioKey(null);
      context.audioPlayer.removePlayBackListener();
    }
  };
  return (
    <View
      style={[
        context.styles.audioRow as object,
        {
          width: bubbleWidth,
          height: 36,
          minHeight: 36,
          maxHeight: 36,
          justifyContent: context.isSelf ? 'flex-end' : 'flex-start',
          backgroundColor: context.isSelf
            ? 'rgba(74,144,217,0.12)'
            : 'rgba(0,0,0,0.06)',
        },
      ]}
    >
      {!context.isSelf ? (
        <TouchableOpacity style={context.styles.audioPlayBtn as object} onPress={onTogglePlay}>
          <IconFont
            name={isPlaying ? 'pause' : 'play'}
            size={20}
            color={context.isSelf ? colors.card : colors.text}
          />
        </TouchableOpacity>
      ) : null}
      <Text
        style={[
          context.styles.audioDuration,
          context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
        ]}
      >
        {durationSec > 0 ? `${durationSec}"` : context.t('chat.message.audio')}
      </Text>
      {!context.isSelf ? null : (
        <TouchableOpacity style={context.styles.audioPlayBtn as object} onPress={onTogglePlay}>
          <IconFont
            name={isPlaying ? 'pause' : 'play'}
            size={20}
            color={context.isSelf ? colors.card : colors.text}
          />
        </TouchableOpacity>
      )}
    </View>
  );
};

const renderUserCard: Renderer = (model, context) => {
  const card = model.decodedContent.userCard;
  const name = card?.nickName ?? context.t('common.user');
  const avatarUrl = resolveAvatarUrl(card?.headImage ?? null);
  return (
    <TouchableOpacity
      activeOpacity={0.9}
      style={context.styles.cardBubble as object}
      onPress={() => context.onPressUserCard(model.message)}
    >
      <View style={context.styles.cardHeader as object}>
        <Avatar
          size={40}
          radius={10}
          uri={avatarUrl}
          name={name.slice(0, 1)}
          style={context.styles.cardAvatar as object}
          textColor={colors.card}
          backgroundColor={colors.primary}
        />
        <View style={context.styles.cardMeta as object}>
          <Text
            style={[
              context.styles.cardTitle,
              context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
            ]}
            numberOfLines={1}
          >
            {name}
          </Text>
          <Text style={context.styles.cardSubtitle as object}>
            {context.t('chat.message.userCard').replace(/^\[|\]$/g, '')}
          </Text>
        </View>
      </View>
      <View style={context.styles.cardDivider as object} />
      <Text style={context.styles.cardSubtitle as object}>
        {context.t('chat.message.userCard').replace(/^\[|\]$/g, '')}
      </Text>
    </TouchableOpacity>
  );
};

const renderGroupCard: Renderer = (model, context) => {
  const card = model.decodedContent.groupCard;
  const name = card?.groupName ?? context.t('chat.box.group');
  const avatarUrl = resolveAvatarUrl(card?.headImage ?? null);
  const isExpired =
    Number(model.message.sendTime) > 0 &&
    Date.now() - Number(model.message.sendTime) > 7 * 24 * 3600 * 1000;
  return (
    <TouchableOpacity
      activeOpacity={0.9}
      style={context.styles.cardBubble as object}
      disabled={isExpired}
      onPress={() => context.onPressGroupCard(model.message)}
    >
      <View style={context.styles.cardHeader as object}>
        <Avatar
          size={40}
          radius={10}
          uri={avatarUrl}
          name={name.slice(0, 1)}
          style={context.styles.cardAvatar as object}
          textColor={colors.card}
          backgroundColor={colors.primary}
        />
        <View style={context.styles.cardMeta as object}>
          <Text
            style={[
              context.styles.cardTitle,
              context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
            ]}
            numberOfLines={1}
          >
            {name}
          </Text>
          <Text style={context.styles.cardSubtitle as object}>
            {context.t('chat.message.groupCard').replace(/^\[|\]$/g, '')}
          </Text>
        </View>
      </View>
      <View style={context.styles.cardDivider as object} />
      <View style={context.styles.cardFooter as object}>
        <Text style={context.styles.cardSubtitle as object}>
          {context.t('chat.message.groupCard').replace(/^\[|\]$/g, '')}
        </Text>
        {isExpired ? (
          <Text style={context.styles.cardExpired as object}>
            {context.t('chat.message.expired')}
          </Text>
        ) : null}
      </View>
    </TouchableOpacity>
  );
};

const renderMergeForward: Renderer = (model, context) => {
  const mf = model.decodedContent.mergeForward;
  const count = Array.isArray(mf?.messages) ? mf!.messages!.length : 0;
  const title =
    formatMergeForwardTitle(mf?.title?.trim() ?? '', context.currentUserId ?? null) ||
    context.t('chat.message.mergeForward');
  return (
    <TouchableOpacity
      activeOpacity={0.85}
      style={context.styles.mergeForwardBubble as object}
      onPress={() => context.onOpenMergeForward?.(model.message)}
    >
      <Text style={context.styles.mergeForwardTitle as object} numberOfLines={2}>
        {title}
      </Text>
      <Text style={context.styles.mergeForwardCountLine as object}>
        {context.t('chat.mergeForwardCount', { count })}
      </Text>
    </TouchableOpacity>
  );
};

const renderSticker: Renderer = (model, context) => {
  const sticker = model.decodedContent.sticker;
  const stickerUrl = resolveAvatarUrl(
    sticker?.url ?? (sticker as { imageUrl?: string })?.imageUrl ?? '',
  );
  if (!stickerUrl) {
    return (
      <Text
        style={[
          context.styles.bubbleText,
          context.isSelf
            ? context.styles.bubbleTextSelf
            : context.styles.bubbleTextOther,
        ]}
      >
        {context.t('chat.message.sticker')}
      </Text>
    );
  }
  return (
    <TouchableOpacity
      activeOpacity={0.9}
      onLongPress={event =>
        context.onLongPressMessage(model.message, {
          x: event.nativeEvent.pageX,
          y: event.nativeEvent.pageY,
        })
      }
      onPress={() => context.setPreviewImageUrl(stickerUrl)}
    >
      <context.CachedImage
        url={stickerUrl}
        style={{ width: 120, height: 120, borderRadius: 8 }}
      />
    </TouchableOpacity>
  );
};

const renderLocation: Renderer = (model, context) => {
  const loc = model.decodedContent.location;
  const latitude = Number(loc?.latitude ?? loc?.lat);
  const longitude = Number(loc?.longitude ?? loc?.lng);
  const name = loc?.name?.trim() || context.t('chat.message.location');
  const address = loc?.address?.trim() || '';
  const canOpenMap = Number.isFinite(latitude) && Number.isFinite(longitude);
  return (
    <TouchableOpacity
      activeOpacity={0.9}
      style={context.styles.cardBubble as object}
      onLongPress={event =>
        context.onLongPressMessage(model.message, {
          x: event.nativeEvent.pageX,
          y: event.nativeEvent.pageY,
        })
      }
      onPress={async () => {
        if (!canOpenMap) return;
        const url = `https://maps.google.com/?q=${latitude},${longitude}`


        try {
          await context.openUrl(url);
        } catch {
          Toast.show(context.t('chat.box.downloadFailed'), { type: 'info' });
        }
      }}
    >
      <View style={context.styles.cardHeader as object}>
        <Text
          style={[
            context.styles.cardSubtitle,
            { color: context.isSelf ? colors.card : colors.primary },
          ]}
        >
          LOC
        </Text>
        <View style={context.styles.cardMeta as object}>
          <Text
            style={[
              context.styles.cardTitle,
              context.isSelf
                ? context.styles.bubbleTextSelf
                : context.styles.bubbleTextOther,
            ]}
            numberOfLines={1}
          >
            {name}
          </Text>
          {address ? (
            <Text style={context.styles.cardSubtitle as object} numberOfLines={2}>
              {address}
            </Text>
          ) : null}
        </View>
      </View>
    </TouchableOpacity>
  );
};

const renderRtc: Renderer = (model, context) => {
  const raw = model.message.content ?? '';
  const formatted = formatKeyedSystemMessage(raw, context.currentUserId ?? null);
  return (
    <TouchableOpacity
      activeOpacity={0.9}
      style={context.styles.rtcMessageRow as object}
      onPress={() => context.onPressRtCall(model.message)}
    >
      <IconFontFallback
        name={model.message.type === MESSAGE_TYPE.ACT_RT_VIDEO ? 'video' : 'call'}
        size={20}
        color={context.isSelf ? colors.card : colors.text}
      />
      <Text
        style={[
          context.styles.rtcMessageText,
          context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
        ]}
      >
        {formatted || context.t('chat.box.retryCall')}
      </Text>
    </TouchableOpacity>
  );
};

const renderFallback: Renderer = (model, context) => (
  <Text
    style={[
      context.styles.bubbleText,
      context.isSelf ? context.styles.bubbleTextSelf : context.styles.bubbleTextOther,
    ]}
  >
    {(() => {
      const raw = model.message.content ?? '';
      // 兜底也尝试 keyed 解析，避免少数 fallback 类型出现 `{"key":"..."}` 直显
      const parsed = raw.startsWith('{')
        ? formatKeyedSystemMessage(raw, context.currentUserId ?? null)
        : raw;
      return parsed || context.t('chat.message.unsupported');
    })()}
  </Text>
);

const RENDERERS: Record<string, Renderer> = {
  text: renderText,
  image: renderImage,
  file: renderFile,
  video: renderVideo,
  audio: renderAudio,
  userCard: renderUserCard,
  groupCard: renderGroupCard,
  sticker: renderSticker,
  location: renderLocation,
  mergeForward: renderMergeForward,
  rtc: renderRtc,
  tip: renderTip,
  fallback: renderFallback,
};

export function renderMessageBody(
  model: MessageRenderModel,
  context: MessageBodyRenderContext,
): React.ReactNode {
  const renderer = RENDERERS[model.kind] ?? RENDERERS.fallback;
  return renderer(model, context);
}
