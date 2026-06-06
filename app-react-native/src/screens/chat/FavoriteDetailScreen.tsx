import React, { useEffect, useMemo, useState } from 'react';
import {
  Image,
  Linking,
  Modal,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { useNavigation, useRoute } from '@react-navigation/native';
import type { RouteProp } from '@react-navigation/native';
import type { NativeStackNavigationProp } from '@react-navigation/native-stack';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useTranslation } from 'react-i18next';
import { colors } from '../../theme/colors';
import { NavHeader } from '../../components/common/NavHeader';
import { Toast } from '../../components/common/Toast';
import { useAppSelector } from '../../store';
import * as chatDb from '../../services/database/chatDb';
import type { ChatStackParamList } from '../../navigation/types';
import {
  messagesToForwardItems,
  setForwardMessages,
} from '../../services/forwardState';
import type { FavoriteItem, FavoriteMessageSnapshot, Message } from '../../types';
import { decodeMessageContent } from '../../chat/domain/messageContentDecoder';
import { formatKeyedSystemMessage } from '../../chat/domain/i18nKeyedMessage';
import { MESSAGE_STATUS } from '../../constants/enums';
import { resolveAvatarUrl } from '../../utils';
import { EmojiText } from '../../components/chat/EmojiText';

type Route = RouteProp<ChatStackParamList, 'FavoriteDetail'>;
type StackNav = NativeStackNavigationProp<ChatStackParamList, 'FavoriteDetail'>;

function parseChatId(
  chatId: string,
): { type: 'PRIVATE' | 'GROUP' | 'SYSTEM'; targetId: number } | null {
  const m = chatId.match(/^(PRIVATE|GROUP|SYSTEM)_(\d+)$/);
  if (!m) return null;
  const type = m[1] as 'PRIVATE' | 'GROUP' | 'SYSTEM';
  const targetId = Number(m[2]);
  if (!Number.isFinite(targetId)) return null;
  return { type, targetId };
}

export function FavoriteDetailScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<StackNav>();
  const route = useRoute<Route>();
  const userId = useAppSelector(s => s.auth.user?.id);
  const [favorite, setFavorite] = useState<FavoriteItem | null>(null);
  const [snapshot, setSnapshot] = useState<FavoriteMessageSnapshot | null>(null);
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);

  useEffect(() => {
    if (!userId) return;
    chatDb.getFavoriteById(userId, route.params.id).then(item => {
      if (!item) {
        setFavorite(null);
        setSnapshot(null);
        return;
      }
      setFavorite(item);
      try {
        setSnapshot(JSON.parse(item.payload) as FavoriteMessageSnapshot);
      } catch {
        setSnapshot(null);
      }
    });
  }, [route.params.id, userId]);

  const message = useMemo((): Message | null => {
    if (!favorite || !snapshot) return null;
    return {
      id: snapshot.id ?? favorite.messageId ?? 0,
      chatId: favorite.chatId,
      sendId: snapshot.sendId ?? 0,
      type: snapshot.type,
      content: snapshot.content ?? '',
      sendTime: snapshot.sendTime ?? favorite.createdAt,
      status: snapshot.status ?? MESSAGE_STATUS.READED,
      selfSend: snapshot.selfSend ?? false,
      quoteMessageId: snapshot.quoteMessageId,
      quoteMessage: snapshot.quoteMessage ?? undefined,
      senderName: snapshot.senderName,
      senderAvatar: snapshot.senderAvatar,
    };
  }, [favorite, snapshot]);

  const model = useMemo(
    () => (message ? decodeMessageContent(message) : null),
    [message],
  );

  const onRemove = async () => {
    if (!userId) return;
    await chatDb.removeFavorite(userId, route.params.id);
    Toast.show(t('chat.favorite.removed'), { type: 'success' });
    navigation.goBack();
  };

  const onForward = () => {
    if (!message) {
      Toast.show(t('chat.favorite.forwardUnavailable'), { type: 'info' });
      return;
    }
    setForwardMessages(messagesToForwardItems([message]));
    navigation.navigate('ContactSelector', {
      type: 'forward_message',
      targetId: 0,
    });
  };

  const gotoChat = () => {
    if (!favorite?.chatId) return;
    const parsed = parseChatId(favorite.chatId);
    if (!parsed) {
      Toast.show(t('chat.favorite.gotoChatFailed'), { type: 'info' });
      return;
    }
    const mid = favorite.messageId;
    (
      navigation.navigate as (
        name: string,
        params: {
          chatId: string;
          type: 'PRIVATE' | 'GROUP' | 'SYSTEM';
          targetId: number;
          targetMessageId?: number;
        },
      ) => void
    )('ChatBox', {
      chatId: favorite.chatId,
      type: parsed.type,
      targetId: parsed.targetId,
      ...(mid && mid > 0 ? { targetMessageId: mid } : {}),
    });
  };

  const body = useMemo(() => {
    if (!message || !model) {
      return <Text style={styles.fallback}>-</Text>;
    }
    const dc = model.decodedContent;
    switch (model.kind) {
      case 'text': {
        const rawText = message.content || '';
        const looksKeyed =
          rawText.trim().startsWith('{') && /"key"\s*:/.test(rawText);
        const safeText = looksKeyed
          ? formatKeyedSystemMessage(rawText, null) || rawText
          : rawText;
        return <EmojiText content={safeText} style={styles.textBody} />;
      }
      case 'image': {
        const thumb =
          resolveAvatarUrl(
            dc.image?.thumbUrl ?? dc.image?.originUrl ?? dc.image?.url ?? '',
          ) ?? '';
        const origin =
          resolveAvatarUrl(
            dc.image?.originUrl ?? dc.image?.url ?? dc.image?.thumbUrl ?? '',
          ) ?? thumb;
        if (!thumb) {
          return (
            <Text style={styles.fallback}>{t('chat.message.image')}</Text>
          );
        }
        return (
          <TouchableOpacity
            activeOpacity={0.9}
            onPress={() => setPreviewUrl(origin || thumb)}
          >
            <Image source={{ uri: thumb }} style={styles.media} />
          </TouchableOpacity>
        );
      }
      case 'sticker': {
        const url =
          resolveAvatarUrl(dc.sticker?.url ?? dc.sticker?.imageUrl ?? '') ?? '';
        if (!url) {
          return (
            <Text style={styles.fallback}>{t('chat.message.sticker')}</Text>
          );
        }
        return (
          <TouchableOpacity
            activeOpacity={0.9}
            onPress={() => setPreviewUrl(url)}
          >
            <Image source={{ uri: url }} style={styles.sticker} />
          </TouchableOpacity>
        );
      }
      case 'video': {
        const cover = resolveAvatarUrl(dc.video?.coverUrl ?? '') ?? '';
        const dur = Number(dc.video?.duration) || 0;
        return (
          <View>
            {cover ? (
              <Image source={{ uri: cover }} style={styles.media} />
            ) : null}
            <Text style={styles.meta}>
              {dur > 0
                ? `${Math.floor(dur / 60)}:${(dur % 60).toString().padStart(2, '0')}`
                : t('chat.message.video')}
            </Text>
          </View>
        );
      }
      case 'file':
        return (
          <Text style={styles.textBody}>
            {(dc.file?.name ?? dc.file?.fileName ?? t('common.file')) +
              (dc.file?.size != null ? ` (${dc.file.size})` : '')}
          </Text>
        );
      case 'audio':
        return (
          <Text style={styles.textBody}>
            {t('chat.message.audio')}{' '}
            {dc.audio?.duration != null ? `${dc.audio.duration}"` : ''}
          </Text>
        );
      case 'location': {
        const loc = dc.location;
        const lat = Number(loc?.latitude ?? loc?.lat);
        const lng = Number(loc?.longitude ?? loc?.lng);
        const name = loc?.name?.trim() || t('chat.message.location');
        const addr = loc?.address?.trim() || '';
        const canOpen = Number.isFinite(lat) && Number.isFinite(lng);
        return (
          <TouchableOpacity
            disabled={!canOpen}
            onPress={() => {
              if (!canOpen) return;
              void Linking.openURL(
                `https://maps.google.com/?q=${lat},${lng}`


              ).catch(() => {});
            }}
          >
            <Text style={styles.textBody}>{name}</Text>
            {addr ? <Text style={styles.meta}>{addr}</Text> : null}
          </TouchableOpacity>
        );
      }
      case 'userCard':
        return (
          <Text style={styles.textBody}>
            {t('chat.message.userCard')}{' '}
            {dc.userCard?.nickName ?? ''}
          </Text>
        );
      case 'groupCard':
        return (
          <Text style={styles.textBody}>
            {t('chat.message.groupCard')}{' '}
            {dc.groupCard?.groupName ?? ''}
          </Text>
        );
      case 'mergeForward': {
        const mf = dc.mergeForward;
        const count = Array.isArray(mf?.messages) ? mf!.messages!.length : 0;
        // title 可能是旧版字符串或 `{"key":"merge.title.*"}` keyed JSON
        const titleRaw = mf?.title?.trim() ?? '';
        const titleStr = titleRaw
          ? formatKeyedSystemMessage(titleRaw, null) || titleRaw
          : '';
        return (
          <Text style={styles.textBody}>
            {(titleStr || t('chat.message.mergeForward')) +
              ` · ${t('chat.mergeForwardCount', { count })}`}
          </Text>
        );
      }
      default: {
        // 兜底：未识别类型直接显示 content；若是 keyed JSON 则先格式化
        const rawDefault = message.content || '';
        const looksKeyedDef =
          rawDefault.trim().startsWith('{') && /"key"\s*:/.test(rawDefault);
        const safeDefault = looksKeyedDef
          ? formatKeyedSystemMessage(rawDefault, null) || rawDefault
          : rawDefault;
        return (
          <Text style={styles.textBody}>{safeDefault || '-'}</Text>
        );
      }
    }
  }, [message, model, t]);

  const canGotoChat =
    !!favorite &&
    parseChatId(favorite.chatId) != null &&
    !favorite.chatId.startsWith('SYSTEM_');

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('chat.favorite.detailTitle')}
        onBack={() => navigation.goBack()}
      />
      <ScrollView style={styles.scroll} contentContainerStyle={styles.body}>
        <View style={styles.card}>{body}</View>
        {favorite?.preview ? (
          <Text style={styles.previewHint} numberOfLines={3}>
            {favorite.preview}
          </Text>
        ) : null}
        {canGotoChat ? (
          <TouchableOpacity
            style={styles.secondaryBtn}
            activeOpacity={0.85}
            onPress={gotoChat}
          >
            <Text style={styles.secondaryBtnText}>
              {t('chat.favorite.gotoChat')}
            </Text>
          </TouchableOpacity>
        ) : null}
        <TouchableOpacity
          style={styles.secondaryBtn}
          activeOpacity={0.85}
          onPress={onForward}
          disabled={!message}
        >
          <Text
            style={[
              styles.secondaryBtnText,
              !message && styles.secondaryBtnTextDisabled,
            ]}
          >
            {t('chat.favorite.forward')}
          </Text>
        </TouchableOpacity>
        <TouchableOpacity style={styles.btn} activeOpacity={0.8} onPress={onRemove}>
          <Text style={styles.btnText}>{t('chat.favorite.remove')}</Text>
        </TouchableOpacity>
      </ScrollView>
      <Modal visible={!!previewUrl} transparent animationType="fade">
        <Pressable style={styles.previewOverlay} onPress={() => setPreviewUrl(null)}>
          {previewUrl ? (
            <Image
              source={{ uri: previewUrl }}
              style={styles.previewImg}
              resizeMode="contain"
            />
          ) : null}
        </Pressable>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  body: { padding: 14, paddingBottom: 32 },
  card: { backgroundColor: colors.card, borderRadius: 10, padding: 14 },
  textBody: { color: colors.text, fontSize: 15, lineHeight: 22 },
  fallback: { color: colors.textSecondary, fontSize: 15 },
  meta: { color: colors.textSecondary, fontSize: 13, marginTop: 6 },
  media: { width: '100%', height: 220, borderRadius: 8, backgroundColor: colors.border },
  sticker: { width: 160, height: 160, borderRadius: 8, backgroundColor: colors.border },
  previewHint: {
    marginTop: 10,
    color: colors.textSecondary,
    fontSize: 13,
  },
  secondaryBtn: {
    marginTop: 14,
    borderRadius: 10,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.primary,
    alignItems: 'center',
    paddingVertical: 12,
  },
  secondaryBtnText: { color: colors.primary, fontSize: 15, fontWeight: '600' },
  secondaryBtnTextDisabled: { color: colors.textSecondary },
  btn: {
    marginTop: 12,
    borderRadius: 10,
    backgroundColor: colors.danger,
    alignItems: 'center',
    paddingVertical: 12,
  },
  btnText: { color: colors.card, fontSize: 15, fontWeight: '600' },
  previewOverlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.85)',
    justifyContent: 'center',
    alignItems: 'center',
  },
  previewImg: { width: '100%', height: '80%' },
});
