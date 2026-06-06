import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  Image,
  Modal,
  Pressable,
  TouchableOpacity,
  Dimensions,
  Linking,
  ActivityIndicator,
} from 'react-native';
import { useRoute, useNavigation } from '@react-navigation/native';
import type { RouteProp } from '@react-navigation/native';
import type { NativeStackNavigationProp } from '@react-navigation/native-stack';
import type { BottomTabNavigationProp } from '@react-navigation/bottom-tabs';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useTranslation } from 'react-i18next';
import Video from 'react-native-video';
import AudioRecorderPlayer from 'react-native-audio-recorder-player';
import FileViewer from 'react-native-file-viewer';
import { NavHeader } from '../../components/common/NavHeader';
import { colors } from '../../theme/colors';
import { spacing } from '../../theme/spacing';
import { MESSAGE_TYPE } from '../../constants/enums';
import type { ChatStackParamList, MainTabParamList } from '../../navigation/types';
import { resolveAvatarUrl } from '../../utils';
import { formatChatTime } from '../../utils/date';
import {
  formatKeyedSystemMessage,
  formatMergeForwardTitle,
} from '../../chat/domain/i18nKeyedMessage';
import { getCachedPath, downloadToCache } from '../../services/file/cache';
import { IconFontFallback } from '../../components/common/IconFont';
import { EmojiText } from '../../components/chat/EmojiText';
import { Avatar } from '../../components/common/Avatar';
import { Toast } from '../../components/common/Toast';

type Route = RouteProp<ChatStackParamList, 'ChatMergeForwardDetail'>;
type Nav = NativeStackNavigationProp<ChatStackParamList, 'ChatMergeForwardDetail'>;

const TEXT_COLLAPSE_LINES = 6;

interface InnerRow {
  id: number;
  sendId: number;
  type: number;
  sendNickName?: string;
  sendHeadImage?: string;
  content?: string;
  sendTime?: number;
}

function parseJsonRecord(value: string | undefined): Record<string, unknown> {
  if (!value) return {};
  try {
    const parsed: unknown = JSON.parse(value);
    return typeof parsed === 'object' && parsed !== null && !Array.isArray(parsed)
      ? (parsed as Record<string, unknown>)
      : {};
  } catch {
    return {};
  }
}

function parseNum(v: unknown): number | undefined {
  if (typeof v === 'number' && !Number.isNaN(v)) return Math.trunc(v);
  if (typeof v === 'string' && v.trim() !== '') {
    const n = Number(v);
    return Number.isFinite(n) ? Math.trunc(n) : undefined;
  }
  return undefined;
}

function parseInt64(v: unknown): number {
  return parseNum(v) ?? 0;
}

    const obj = JSON.parse(mergeContent) as Record<string, unknown>;
    const titleRaw = obj.title;
    const titleStr =
      typeof titleRaw === 'string' && titleRaw.trim().length > 0
        ? formatKeyedSystemMessage(titleRaw.trim(), null)
        : '';
    const title = titleStr || t('chat.message.mergeForward');
    const messagesAny = obj.messages;
    if (!Array.isArray(messagesAny)) {
      return { title, totalCount: 0, rows: [] };
    }
    const totalCount = messagesAny.length;
    const rows: InnerRow[] = [];
    messagesAny.forEach((item, idx) => {
      if (!item || typeof item !== 'object' || Array.isArray(item)) return;
      const dict = item as Record<string, unknown>;
      rows.push({
        id: idx,
        sendId: parseInt64(dict.sendId),
        type: parseNum(dict.type) ?? MESSAGE_TYPE.TEXT,
        sendNickName:
          typeof dict.sendNickName === 'string' ? dict.sendNickName : '',
        sendHeadImage:
          typeof dict.sendHeadImage === 'string' ? dict.sendHeadImage : undefined,
        sendTime: parseInt64(dict.sendTime),
        content: typeof dict.content === 'string' ? dict.content : '',
      });
    });
    return { title, totalCount, rows };
  } catch {
    return {
      title: t('chat.message.mergeForward'),
      totalCount: 0,
      rows: [],
    };
  }
}

function formatInnerTime(ms: number): string {
  if (!ms || ms <= 0) return '';
  return formatChatTime(ms);
}

function formatFileSize(bytes: number): string {
  if (bytes >= 1024 * 1024) return `${Math.round(bytes / 1024 / 1024)}MB`;
  if (bytes >= 1024) return `${Math.round(bytes / 1024)}KB`;
  return `${bytes}B`;
}

export function ChatMergeForwardDetailScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation<Nav>();
  const tabNav = useNavigation<BottomTabNavigationProp<MainTabParamList>>();
  const { content } = useRoute<Route>().params;

  const [expandedText, setExpandedText] = useState<Record<string, boolean>>({});
  const [previewImage, setPreviewImage] = useState<string | null>(null);
  const [previewVideo, setPreviewVideo] = useState<string | null>(null);
  const [playingKey, setPlayingKey] = useState<string | null>(null);
  const [downloadingFileKey, setDownloadingFileKey] = useState<string | null>(
    null,
  );

  const audioPlayerRef = useRef(new AudioRecorderPlayer());

  useEffect(() => {
    const p = audioPlayerRef.current;
    return () => {
      p.stopPlayer().catch(() => {});
      p.removePlayBackListener();
    };
  }, []);

  const { title, rows, totalCount } = useMemo(
    () => parseMergeData(content, t),
    [content, t],
  );

  const toggleAudio = useCallback(
    async (key: string, audioUrl: string) => {
      const p = audioPlayerRef.current;
      if (playingKey === key) {
        await p.stopPlayer().catch(() => {});
        p.removePlayBackListener();
        setPlayingKey(null);
        return;
      }
      await p.stopPlayer().catch(() => {});
      p.removePlayBackListener();
      try {
        const resolved = resolveAvatarUrl(audioUrl) ?? audioUrl;
        const local =
          (await getCachedPath(resolved)) ??
          (await downloadToCache(resolved));
        setPlayingKey(key);
        p.addPlayBackListener(e => {
          if (e.duration > 0 && e.currentPosition >= e.duration - 120) {
            setPlayingKey(null);
            p.removePlayBackListener();
          }
        });
        await p.startPlayer(local);
      } catch {
        setPlayingKey(null);
        p.removePlayBackListener();
      }
    },
    [playingKey],
  );

  const openUserCard = useCallback(
    (userId: number) => {
      if (!userId) return;
      tabNav.navigate('Friend', {
        screen: 'FriendDetail',
        params: { friendId: userId },
      });
    },
    [tabNav],
  );

  const openGroupCard = useCallback(
    (groupId: number) => {
      if (!groupId) return;
      tabNav.navigate('Group', {
        screen: 'GroupDetail',
        params: { groupId },
      });
    },
    [tabNav],
  );

  const openLocalFile = useCallback(async (path: string) => {
    if (/^https?:\/\ // i.test) {


      await Linking.openURL(path);
      return;
    }
    const normalizedPath = path.startsWith('file: // ')


      ? path.replace('file: // ', '')


      : path;
    await FileViewer.open(normalizedPath, {
      showOpenWithDialog: true,
      showAppsSuggestions: true,
    });
  }, []);

  const onPressInnerFile = useCallback(
    async (rowKey: string, fileUrl: string, fileName: string) => {
      if (!fileUrl || downloadingFileKey) return;
      setDownloadingFileKey(rowKey);
      try {
        const resolvedUrl = resolveAvatarUrl(fileUrl) ?? fileUrl;
        try {
          await Linking.openURL(resolvedUrl);
          return;
        } catch {
        const local = await downloadToCache(resolvedUrl, fileName);
        if (/^https?:\/\ // i.test) {


          await Linking.openURL(local);
          return;
        }
        await openLocalFile(local);
      } catch {
        try {
          const resolvedUrl = resolveAvatarUrl(fileUrl) ?? fileUrl;
          await Linking.openURL(resolvedUrl);
        } catch {
          Toast.show(t('chat.box.downloadFailed'), { type: 'error' });
        }
      } finally {
        setDownloadingFileKey(null);
      }
    },
    [downloadingFileKey, openLocalFile, t],
  );

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader title={title} onBack={() => navigation.goBack()} />
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={{ paddingBottom: insets.bottom + 24 }}
      >
        <View style={styles.countWrap}>
          <Text style={styles.count}>
            {t('chat.mergeForwardCount', { count: totalCount })}
          </Text>
        </View>
        {rows.map((row, index) => {
          const rowKey = `mf-${row.id}-${row.sendTime ?? 0}-${index}`;
          const avatarUrl = resolveAvatarUrl(row.sendHeadImage ?? null);
          return (
            <View key={rowKey} style={styles.rowOuter}>
              <Avatar
                uri={avatarUrl ?? undefined}
                name={row.sendNickName}
                size={40}
                radius={6}
              />
              <View style={styles.rowMain}>
                <View style={styles.rowTop}>
                  <Text style={styles.name} numberOfLines={1}>
                    {row.sendNickName || '—'}
                  </Text>
                  <Text style={styles.time} numberOfLines={1}>
                    {formatInnerTime(row.sendTime ?? 0)}
                  </Text>
                </View>
                <InnerPreview
                  row={row}
                  rowKey={rowKey}
                  t={t}
                  expanded={expandedText[rowKey] === true}
                  onToggleExpand={() =>
                    setExpandedText(prev => ({
                      ...prev,
                      [rowKey]: !prev[rowKey],
                    }))
                  }
                  playingKey={playingKey}
                  onToggleAudio={toggleAudio}
                  onPressImage={setPreviewImage}
                  onPressVideo={setPreviewVideo}
                  onPressUserCard={openUserCard}
                  onPressGroupCard={openGroupCard}
                  navigation={navigation}
                  fileDownloading={downloadingFileKey === rowKey}
                  onPressFile={onPressInnerFile}
                />
              </View>
            </View>
          );
        })}
      </ScrollView>

      <Modal
        visible={previewImage != null}
        transparent
        animationType="fade"
        onRequestClose={() => setPreviewImage(null)}
      >
        <View style={styles.modalRoot}>
          <Pressable style={StyleSheet.absoluteFill} onPress={() => setPreviewImage(null)} />
          {previewImage ? (
            <Image
              source={{ uri: previewImage }}
              style={styles.fullImage}
              resizeMode="contain"
            />
          ) : null}
        </View>
      </Modal>

      <Modal
        visible={previewVideo != null}
        transparent
        animationType="fade"
        onRequestClose={() => setPreviewVideo(null)}
      >
        <View style={styles.modalRoot}>
          <Pressable style={StyleSheet.absoluteFill} onPress={() => setPreviewVideo(null)} />
          {previewVideo ? (
            <Video
              source={{ uri: previewVideo }}
              style={styles.fullVideo}
              controls
              resizeMode="contain"
            />
          ) : null}
        </View>
      </Modal>
    </View>
  );
}

function InnerPreview({
  row,
  rowKey,
  t,
  expanded,
  onToggleExpand,
  playingKey,
  onToggleAudio,
  onPressImage,
  onPressVideo,
  onPressUserCard,
  onPressGroupCard,
  navigation,
  fileDownloading,
  onPressFile,
}: {
  row: InnerRow;
  rowKey: string;
  t: (k: string, o?: Record<string, unknown>) => string;
  expanded: boolean;
  onToggleExpand: () => void;
  playingKey: string | null;
  onToggleAudio: (key: string, url: string) => void;
  onPressImage: (uri: string) => void;
  onPressVideo: (uri: string) => void;
  onPressUserCard: (userId: number) => void;
  onPressGroupCard: (groupId: number) => void;
  navigation: Nav;
  fileDownloading: boolean;
  onPressFile: (rowKey: string, url: string, fileName: string) => void;
}) {
  const type = row.type;

  if (type === MESSAGE_TYPE.MERGE_FORWARD) {
    let mfTitle = t('chat.message.mergeForward');
    let count = 0;
    try {
      const p = parseJsonRecord(row.content);
      const tr = p.title;
      if (typeof tr === 'string' && tr.trim()) {
        mfTitle = formatMergeForwardTitle(tr.trim(), null) || tr.trim();
      }
      const msgs = p.messages;
      if (Array.isArray(msgs)) count = msgs.length;
    } catch {
    const j = parseJsonRecord(row.content);
    const fileUrl = typeof j.url === 'string' ? j.url : '';
    const fileName =
      (typeof j.name === 'string' && j.name) ||
      (typeof j.fileName === 'string' && j.fileName) ||
      t('common.file');
    const fileSize = Number(j.size) || 0;
    if (!fileUrl) {
      return (
        <Text style={styles.preview}>{t('chat.message.file')}</Text>
      );
    }
    return (
      <TouchableOpacity
        style={styles.fileBubble}
        onPress={() => onPressFile(rowKey, fileUrl, fileName)}
        activeOpacity={0.7}
        disabled={fileDownloading}
      >
        <View style={styles.fileRow}>
          {fileDownloading ? (
            <ActivityIndicator size="small" color={colors.primary} />
          ) : (
            <IconFontFallback name="file" size={24} color={colors.text} />
          )}
          <View style={styles.fileInfo}>
            <Text style={styles.fileName} numberOfLines={1}>
              {fileName}
            </Text>
            <Text style={styles.fileSize}>{formatFileSize(fileSize)}</Text>
          </View>
        </View>
        <Text style={styles.fileTapHint}>{t('chat.box.tapToDownload')}</Text>
      </TouchableOpacity>
    );
  }

  if (type === MESSAGE_TYPE.STICKER) {
    const j = parseJsonRecord(row.content);
    const u =
      typeof j.url === 'string' ? resolveAvatarUrl(j.url) ?? j.url : null;
    if (u) {
      return (
        <Image
          source={{ uri: u }}
          style={styles.stickerImg}
          resizeMode="contain"
        />
      );
    }
    return (
      <Text style={styles.preview}>{t('chat.message.emoji')}</Text>
    );
  }

  if (type === MESSAGE_TYPE.IMAGE) {
    try {
      const j = JSON.parse(row.content ?? '{}') as {
        thumbUrl?: string;
        originUrl?: string;
      };
      const u = j.thumbUrl || j.originUrl;
      const uri = u ? resolveAvatarUrl(u) : null;
      if (uri) {
        const full = (j.originUrl && resolveAvatarUrl(j.originUrl)) || uri;
        return (
          <TouchableOpacity
            activeOpacity={0.9}
            onPress={() => onPressImage(full)}
          >
            <Image source={{ uri }} style={styles.thumb} resizeMode="cover" />
          </TouchableOpacity>
        );
      }
    } catch {
      const j = JSON.parse(row.content ?? '{}') as {
        videoUrl?: string;
        url?: string;
        coverUrl?: string;
      };
      const videoUrl = resolveAvatarUrl(j.videoUrl || j.url || '') ?? '';
      const cover = j.coverUrl ? resolveAvatarUrl(j.coverUrl) : null;
      return (
        <TouchableOpacity
          activeOpacity={0.9}
          style={styles.videoBox}
          onPress={() => videoUrl && onPressVideo(videoUrl)}
        >
          {cover ? (
            <Image source={{ uri: cover }} style={styles.videoCover} />
          ) : (
            <View style={[styles.videoCover, styles.videoPh]}>
              <IconFontFallback name="video" size={40} color={colors.textSecondary} />
            </View>
          )}
          <View style={styles.playIcon}>
            <IconFontFallback name="play" size={28} color={colors.card} />
          </View>
        </TouchableOpacity>
      );
    } catch {
      const j = JSON.parse(row.content ?? '{}') as { url?: string; duration?: number };
      const url = j.url ?? '';
      const dur = Math.round(Number(j.duration) || 0);
      const isPlaying = playingKey === rowKey;
      return (
        <TouchableOpacity
          style={styles.audioRow}
          onPress={() => url && onToggleAudio(rowKey, url)}
          activeOpacity={0.85}
        >
          <IconFontFallback
            name={isPlaying ? 'pause' : 'play'}
            size={22}
            color={colors.primary}
          />
          <Text style={styles.preview}>
            {dur > 0 ? `${dur}"` : t('chat.message.audio')}
          </Text>
        </TouchableOpacity>
      );
    } catch {
      const j = JSON.parse(row.content ?? '{}') as Record<string, unknown>;
      const userId = Number(j.userId ?? j.id ?? 0);
      const name =
        (typeof j.nickName === 'string' && j.nickName) ||
        (typeof j.userName === 'string' && j.userName) ||
        t('chat.message.userCard');
      return (
        <TouchableOpacity
          style={styles.cardBox}
          onPress={() => userId > 0 && onPressUserCard(userId)}
          activeOpacity={0.85}
        >
          <Text style={styles.preview} numberOfLines={2}>
            {name}
          </Text>
          <Text style={styles.cardHint}>{t('chat.message.userCard')}</Text>
        </TouchableOpacity>
      );
    } catch {
      const j = JSON.parse(row.content ?? '{}') as Record<string, unknown>;
      const groupId = Number(j.groupId ?? j.id ?? 0);
      const name =
        (typeof j.groupName === 'string' && j.groupName) ||
        t('chat.message.groupCard');
      return (
        <TouchableOpacity
          style={styles.cardBox}
          onPress={() => groupId > 0 && onPressGroupCard(groupId)}
          activeOpacity={0.85}
        >
          <Text style={styles.preview} numberOfLines={2}>
            {name}
          </Text>
          <Text style={styles.cardHint}>{t('chat.message.groupCard')}</Text>
        </TouchableOpacity>
      );
    } catch {
  const raw = row.content ?? '';
  const useCollapse =
    raw.length > 160 || raw.split('\n').length > TEXT_COLLAPSE_LINES;
  const collapsed = useCollapse && !expanded;
  const body = (
    <EmojiText
      content={raw}
      style={styles.preview}
      numberOfLines={collapsed ? TEXT_COLLAPSE_LINES : undefined}
    />
  );
  if (!useCollapse) return body;
  return (
    <Pressable onPress={onToggleExpand}>
      {body}
      <Text style={styles.expandLink}>
        {expanded ? t('chat.box.collapseText') : t('chat.box.expandText')}
      </Text>
    </Pressable>
  );
}

const { width: W } = Dimensions.get('window');

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  scroll: { flex: 1 },
  countWrap: {
    paddingHorizontal: 12,
    paddingTop: 12,
  },
  count: { fontSize: 12, color: colors.textSecondary },
  rowOuter: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  rowMain: {
    flex: 1,
    marginLeft: spacing.md,
    minWidth: 0,
  },
  rowTop: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 4,
    gap: 8,
  },
  name: {
    flex: 1,
    fontSize: 12,
    fontWeight: '500',
    color: colors.textSecondary,
  },
  time: {
    fontSize: 12,
    color: colors.textSecondary,
    flexShrink: 0,
  },
  preview: { fontSize: 15, color: colors.text },
  thumb: { width: 120, height: 120, borderRadius: 8 },
  stickerImg: { width: 100, height: 100 },
  videoBox: { width: 200, height: 120, borderRadius: 8, overflow: 'hidden' },
  videoCover: { width: '100%', height: '100%' },
  videoPh: {
    backgroundColor: colors.border,
    justifyContent: 'center',
    alignItems: 'center',
  },
  playIcon: {
    ...StyleSheet.absoluteFillObject,
    justifyContent: 'center',
    alignItems: 'center',
  },
  audioRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    paddingVertical: 4,
  },
  fileBubble: {
    maxWidth: 280,
    paddingVertical: 8,
    paddingHorizontal: 10,
    backgroundColor: colors.card,
    borderRadius: 8,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
  },
  fileRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  fileInfo: { flex: 1, minWidth: 0 },
  fileName: { fontSize: 15, color: colors.text },
  fileSize: { fontSize: 12, color: colors.textSecondary, marginTop: 2 },
  fileTapHint: { fontSize: 11, color: colors.textSecondary, marginTop: 4 },
  cardBox: {
    paddingVertical: 6,
  },
  cardHint: { fontSize: 12, color: colors.textSecondary, marginTop: 4 },
  mergeForwardBubble: {
    maxWidth: 280,
    paddingVertical: 10,
    paddingHorizontal: 12,
    backgroundColor: colors.card,
    borderRadius: 8,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
  },
  mergeForwardTitle: {
    fontSize: 15,
    fontWeight: '500',
    color: colors.text,
  },
  mergeForwardCountLine: {
    fontSize: 12,
    marginTop: 6,
    color: colors.textSecondary,
  },
  expandLink: { fontSize: 12, marginTop: 4, color: colors.primary },
  modalRoot: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.92)',
    justifyContent: 'center',
    alignItems: 'center',
  },
  fullImage: { width: W - 24, height: W - 24 },
  fullVideo: { width: W - 24, height: (W - 24) * 0.75 },
});
