
import pasteboard from '@ohos.pasteboard';
import picker from '@ohos.file.picker';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import fs from '@ohos.file.fs';
import { LengthMetrics } from '@kit.ArkUI';
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import { getMessageTypeDesc, MessageType, MessageStatus, getContentPreview } from '../../core/common/constants/MessageConstants';
import { CHAT_MESSAGE_PAGE_SIZE } from '../../core/common/constants/ChatPagingConstants';
import type { Message, QuoteMessageRef } from '../../core/domain/model/Message';
import type { SendMessageOptions } from '../../core/domain/repository/ChatRepository';
import type { Chat } from '../../core/domain/model/Chat';
import { ChatType } from '../../core/domain/model/Chat';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { Routes } from '../../core/navigation/Routes';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { formatKeyedTipMessage } from '../../core/common/util/KeyedTipFormatter';
import type { IResourceManager } from '../../core/common/util/KeyedTipFormatter';
import { RtcCallManager, createPrivateCallLegacyParams } from '../../feature/rtc/domain/RtcCallManager';
import { getGroupCallInfoApi, rtcGroupJoinApi } from '../../feature/rtc/data/api/RtcApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { ensureChatDraftsLoaded, getChatDraftSync, saveChatDraft } from '../../core/common/store/ChatDraftStore';
import { isMessageFavorited, toggleFavoriteMessage } from '../../core/common/store/FavoriteLocalStore';
import { clearPendingScrollToMessageId, getPendingScrollToMessageId } from './ChatNavigationPending';
import { takePendingAtUserIds } from './ChatAtPickPending';
import {
  ensureRemoteMediaCached,
  getFileExtFromDisplayName,
  openCachedFileWithSystemApp
} from '../../core/common/cache/MediaDownloadCache';
import { playVoiceFromPath, stopVoicePlayback, setPlayStateCallback, getPlayingMessageId } from '../../core/common/media/VoicePlayback';
import emitter from '@ohos.events.emitter';
import { LOCATION_PICK_SEND_EVENT_ID } from '../../core/common/event/LocationPickEvents';
import { OCR_RESULT_SEND_EVENT_ID } from '../../core/common/event/OcrResultEvents';
import { displayLabelFromContent } from '../../core/common/util/LocationMessageUtils';
import { ocrTextFromImageUrl } from '../../core/common/media/OcrUtils';
import {
  cancelVoiceRecording,
  startVoiceRecording,
  stopVoiceRecording
} from '../../core/common/media/VoiceRecorderSession';
import type { VoiceStopResult } from '../../core/common/media/VoiceRecorderSession';
import { CHAT_EMOJI_PALETTE } from '../../core/common/constants/ChatEmojiPalette';
import {
  getCustomStickersApi,
  getStickerAlbumsApi,
  getStickersByAlbumApi,
  type CustomStickerDto,
  type StickerAlbumDto,
  type StickerDto
} from '../../feature/chat/data/api/StickerApi';
import { getGroupMembersApi, getGroupDetailApi, getGroupMemberDisplayName, type GroupMemberResponse } from '../../feature/group/data/api/GroupApi';

interface IImageContent {
  url?: string;
  thumbUrl?: string;
}

interface IFileContent {
  url: string;
  name: string;
  size?: number;
}

interface IVideoContent {
  url?: string;
  videoUrl?: string;
  src?: string;
  coverUrl?: string;
  thumbUrl?: string;
  poster?: string;
}
interface IAudioContent {
  url?: string;
  duration?: number;
}
interface IStickerContent {
  url?: string;
  thumbUrl?: string;
  imageUrl?: string;
}
interface ICardUserContent {
  userId?: number;
  nickName?: string;
  headImage?: string;
}
interface ICardGroupContent {
  groupId?: number;
  groupName?: string;
  headImage?: string;
  token?: IGroupCardToken;
}
interface IGroupCardToken {
  token?: string;
  type?: number;
  expiredIn?: number;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

class PickedFileStat {
  name: string;
  size: number;
  constructor(name: string, size: number) {
    this.name = name;
    this.size = size;
  }
}

export enum InputMode {
  None = 'None',
  Keyboard = 'Keyboard',
  Emoji = 'Emoji',
  Tools = 'Tools',
  Voice = 'Voice'
}


const CHAT_TEXT_COLLAPSED_MAX_LINES: number = 6;

const CHAT_TEXT_LINE_HEIGHT_VP: number = 21;

const CHAT_TEXT_COLLAPSE_CHAR_HEURISTIC: number = 84;

const CHAT_TEXT_EST_CHARS_PER_LINE: number = 14;

interface IToolItem {
  
  id: string;
  title: Resource;
  symbol: Resource;
  selected?: boolean;
  onTap: () => void;
}


interface IStickerJsonContent {
  id: number;
  stickerId: number;
  albumId: number;
  name: string;
  imageUrl: string;
  thumbUrl: string;
  width: number;
  height: number;
}

function parseImageUrl(content: string): string {
  if (!content) return '';
  if (content.startsWith('http')) return content;
  try {
    const o: IImageContent = JSON.parse(content) as IImageContent;
    
    const u = o.thumbUrl ?? o.url ?? '';
    return u;
  } catch {
    return content;
  }
}

function parseVideoUrl(content: string): string {
  if (!content) return '';
  const t = content.trim();
  if (t.startsWith('http://') || t.startsWith('https://')) {
    return t;
  }
  try {
    const o: IVideoContent = JSON.parse(t) as IVideoContent;
    const u = (o.url ?? o.videoUrl ?? o.src ?? '').trim();
    return u;
  } catch {
    return '';
  }
}

function parseVideoCoverUrl(content: string): string {
  if (!content) return '';
  try {
    const o: IVideoContent = JSON.parse(content.trim()) as IVideoContent;
    return (o.coverUrl ?? o.thumbUrl ?? o.poster ?? '').trim();
  } catch {
    return '';
  }
}

function voiceExtFromUrl(u: string): string {
  const base = (u ?? '').split('?')[0];
  const dot = base.lastIndexOf('.');
  if (dot < 0 || dot >= base.length - 1) {
    return '';
  }
  return base.substring(dot + 1).toLowerCase();
}

function parseStickerUrl(content: string): string {
  if (!content) return '';
  if (content.startsWith('http://') || content.startsWith('https://')) return content;
  try {
    const o: IStickerContent = JSON.parse(content) as IStickerContent;
    const u = (o.url ?? o.thumbUrl ?? o.imageUrl ?? '').trim();
    return u;
  } catch {
    return '';
  }
}


function parseAudioUrl(content: string): string {
  if (!content) {
    return '';
  }
  if (content.startsWith('http://') || content.startsWith('https://')) {
    return content;
  }
  try {
    const o = JSON.parse(content) as Record<string, string | undefined>;
    const u = o['url'] ?? o['voiceUrl'] ?? o['audioUrl'] ?? o['src'] ?? o['path'] ?? '';
    return u.trim();
  } catch {
    return '';
  }
}

function parseAudioDurationSec(content: string): number {
  if (!content) return 0;
  try {
    const o: IAudioContent = JSON.parse(content) as IAudioContent;
    const d = o.duration ?? 0;
    return typeof d === 'number' ? d : 0;
  } catch {
    return 0;
  }
}

function parseUserCardContent(content: string): ICardUserContent {
  try {
    return JSON.parse(content) as ICardUserContent;
  } catch {
    const empty: ICardUserContent = {};
    return empty;
  }
}

function parseGroupCardContent(content: string): ICardGroupContent {
  try {
    return JSON.parse(content) as ICardGroupContent;
  } catch {
    const empty: ICardGroupContent = {};
    return empty;
  }
}

function parseFilePayload(content: string): IFileContent {
  const raw = (content ?? '').trim();
  if (raw.length === 0) {
    return { url: '', name: 'file' };
  }
  
  if (raw.startsWith('http://') || raw.startsWith('https://') || raw.startsWith('/')) {
    const parts = raw.split('/');
    const name = parts.length > 0 ? (parts[parts.length - 1] || 'file') : 'file';
    return { url: raw, name: name };
  }
  try {
    type JsonPrimitive = string | number | boolean | null | undefined;
    type JsonRecord = Record<string, JsonPrimitive>;
    const o = JSON.parse(raw) as JsonRecord;
    const url = (typeof o['url'] === 'string' ? o['url'] :
      (typeof o['fileUrl'] === 'string' ? o['fileUrl'] :
        (typeof o['downloadUrl'] === 'string' ? o['downloadUrl'] :
          (typeof o['path'] === 'string' ? o['path'] : '')))).trim();
    const name = (typeof o['name'] === 'string' ? o['name'] :
      (typeof o['fileName'] === 'string' ? o['fileName'] :
        (typeof o['originalName'] === 'string' ? o['originalName'] : 'file'))).trim();
    const rawSize = o['size'];
    const size = typeof rawSize === 'number' ? rawSize : 0;
    return { url, name, size };
  } catch {
    return { url: '', name: 'file' };
  }
}

function formatFileSize(bytes: number): string {
  if (bytes <= 0) return '';
  if (bytes < 1024) return `${bytes}B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)}KB`;
  if (bytes < 1024 * 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)}MB`;
  return `${(bytes / (1024 * 1024 * 1024)).toFixed(1)}GB`;
}

interface TipSegment {
  text: string;
  isUser: boolean;
  userId: number;
}

interface IMessageMenuItem {
  id: string;
  title: Resource;
  symbol: Resource;
  danger?: boolean;
  onTap: () => void;
}

interface ITranslateTarget {
  id: string;
  title: Resource;
}

interface IMergeForwardItem {
  id: number;
  sendId: number;
  type: number;
  sendNickName: string;
  sendHeadImage?: string;
  content: string;
  sendTime: number;
}

interface IMergeForwardPayload {
  title: string;
  messages: IMergeForwardItem[];
  chatType: string;
}

@Component
export struct ChatBoxPage {
  @State inputText: string = '';
  @State inputMode: InputMode = InputMode.None;
  @State messages: Message[] = [];
  @State hasMoreOlder: boolean = true;
  @State quotingMessage: Message | null = null;
  @State atUserIds: number[] = [];
  
  @State inputComposerEpoch: number = 0;
  @State isReceipt: boolean = false;
  @State highlightMessageId: number = 0;
  @State loadingOlder: boolean = false;
  
  @State isChatListAtBottom: boolean = true;
  
  @State chatListNewWhileUpCount: number = 0;
  @State showMessageMenu: boolean = false;
  @State menuMessageKey: string = '';
  @State menuFavorited: boolean = false;
  @State isMultiSelectMode: boolean = false;
  @State selectedMessageKeys: string[] = [];
  @State voiceRecording: boolean = false;
  @State voiceWillCancel: boolean = false;
  @State voiceRecordSec: number = 0;
  private voiceTimerId: number = -1;
  private voiceTrackActive: boolean = false;
  private voiceStartY: number = 0;
  @State playingMsgId: number = 0;
  @State translatePickerOpen: boolean = false;
  @State translatePickingMessageId: number = 0;
  @State translatedTextMap: Map<number, string> = new Map();
  @State translatedLangNameMap: Map<number, string> = new Map();
  @State recallReeditMap: Map<number, string> = new Map();
  
  @State textMessageExpanded: Record<string, boolean> = {};
  
  @State stickerSelectedTab: 'default' | 'custom' | string = 'default'; 
  @State stickerAlbums: StickerAlbumDto[] = [];
  @State stickerAlbumsLoading: boolean = false;
  private stickerAlbumsLoaded: boolean = false;
  @State stickerMap: Map<string, StickerDto[]> = new Map(); 
  @State stickerLoadingMap: Map<string, boolean> = new Map();
  @State customStickers: CustomStickerDto[] = [];
  @State customStickersLoading: boolean = false;
  private customStickersLoaded: boolean = false;
  @Prop @Watch('onChatPropChanged') chat: Chat = {} as Chat;
  onBack: () => void = () => {};
  
  onOpenChatInfo: () => void = () => {};
  private resManager: IResourceManager | null = null;
  private draftDebounceTimerId: number = -1;
  
  private lastMergeForwardOpenAt: number = 0;
  private listScroller: Scroller = new Scroller();
  
  private ignoreListReachStartUntil: number = 0;
  private currentChatId: string = '';
  
  private failedToastKeySet: Set<string> = new Set();
  
  @State groupMemberMap: Map<number, GroupMemberResponse> = new Map();
  private groupMembersLoadedForChatId: string = '';
  @State groupOwnerId: number = 0;
  private atDisplayName(userId: number): string {
    if (userId === -1) {
      return this.resManager != null ? this.resManager.getStringSync($r('app.string.chat_at_all').id) : '@all';
    }
    const mem = this.groupMemberMap.get(userId) ?? null;
    const nm = mem != null ? getGroupMemberDisplayName(mem).trim() : '';
    if (nm.length > 0) {
      return `@${nm}`;
    }
    return `@${userId}`;
  }

  private messageKey(msg: Message): string {
    const t = (msg.tmpId ?? '').trim();
    if (t.length > 0) return `tmp_${t}`;
    return `id_${msg.id}`;
  }

  
  private estimateTextWrappedLines(displayText: string): number {
    const t = (displayText ?? '').trim();
    if (t.length === 0) {
      return 0;
    }
    const cpp = CHAT_TEXT_EST_CHARS_PER_LINE;
    const parts = t.split('\n');
    let sum = 0;
    for (let i = 0; i < parts.length; i++) {
      const seg = parts[i];
      sum += Math.max(1, Math.ceil(seg.length / cpp));
    }
    return sum;
  }

  
  private collapsedRichTextMaxHeightVp(msg: Message, translation: boolean): number {
    if (translation && (msg.id <= 0 || !this.translatedTextMap.has(msg.id))) {
      return -1;
    }
    const raw = translation ? this.translatedTextForMessageId(msg.id) : this.getMessageDisplayText(msg);
    if (!this.textNeedsExpandToggle(raw)) {
      return -1;
    }
    if (this.isTextMessageExpanded(this.messageKey(msg))) {
      return -1;
    }
    const lineH = translation ? CHAT_TEXT_LINE_HEIGHT_VP - 2 : CHAT_TEXT_LINE_HEIGHT_VP;
    return CHAT_TEXT_COLLAPSED_MAX_LINES * lineH;
  }

  
  private textBubblePreferMaxWidth(msg: Message): boolean {
    return this.textNeedsExpandToggle(this.getMessageDisplayText(msg));
  }

  private textNeedsExpandToggle(displayText: string): boolean {
    const t = (displayText ?? '').trim();
    if (t.length === 0) {
      return false;
    }
    const lines = t.split('\n');
    if (lines.length > CHAT_TEXT_COLLAPSED_MAX_LINES) {
      return true;
    }
    if (this.estimateTextWrappedLines(t) > CHAT_TEXT_COLLAPSED_MAX_LINES) {
      return true;
    }
    if (t.length > CHAT_TEXT_COLLAPSE_CHAR_HEURISTIC) {
      return true;
    }
    return false;
  }

  private isTextMessageExpanded(key: string): boolean {
    return this.textMessageExpanded[key] === true;
  }

  private toggleTextMessageExpanded(key: string): void {
    const next: Record<string, boolean> = {};
    const ks = Object.keys(this.textMessageExpanded);
    for (let i = 0; i < ks.length; i++) {
      const k = ks[i];
      if (this.textMessageExpanded[k] === true) {
        next[k] = true;
      }
    }
    next[key] = !this.isTextMessageExpanded(key);
    this.textMessageExpanded = next;
  }

  private textShowExpandControlForTextMsg(msg: Message): boolean {
    const display = this.getMessageDisplayText(msg);
    if (this.textNeedsExpandToggle(display)) {
      return true;
    }
    if (msg.id > 0 && this.translatedTextMap.has(msg.id)) {
      return this.textNeedsExpandToggle(this.translatedTextForMessageId(msg.id));
    }
    return false;
  }

  private textCollapsedMaxLinesForTextMsg(msg: Message): number {
    const display = this.getMessageDisplayText(msg);
    if (!this.textNeedsExpandToggle(display)) {
      return 100000;
    }
    if (this.isTextMessageExpanded(this.messageKey(msg))) {
      return 100000;
    }
    return CHAT_TEXT_COLLAPSED_MAX_LINES;
  }

  private textCollapsedOverflowForTextMsg(msg: Message): TextOverflow {
    const display = this.getMessageDisplayText(msg);
    if (this.textNeedsExpandToggle(display) && !this.isTextMessageExpanded(this.messageKey(msg))) {
      return TextOverflow.Ellipsis;
    }
    return TextOverflow.Clip;
  }

  private textCollapsedMaxLinesForTranslation(msg: Message): number {
    if (msg.id <= 0 || !this.translatedTextMap.has(msg.id)) {
      return 100000;
    }
    const tr = this.translatedTextForMessageId(msg.id);
    if (!this.textNeedsExpandToggle(tr)) {
      return 100000;
    }
    if (this.isTextMessageExpanded(this.messageKey(msg))) {
      return 100000;
    }
    return CHAT_TEXT_COLLAPSED_MAX_LINES;
  }

  private textCollapsedOverflowForTranslation(msg: Message): TextOverflow {
    if (msg.id <= 0 || !this.translatedTextMap.has(msg.id)) {
      return TextOverflow.Clip;
    }
    const tr = this.translatedTextForMessageId(msg.id);
    if (this.textNeedsExpandToggle(tr) && !this.isTextMessageExpanded(this.messageKey(msg))) {
      return TextOverflow.Ellipsis;
    }
    return TextOverflow.Clip;
  }

  private selectableInMultiSelectMode(msg: Message): boolean {
    if (msg.type === MessageType.TIP_TIME || msg.type === MessageType.TIP_TEXT || msg.type === MessageType.SYSTEM_MESSAGE) {
      return false;
    }
    if (msg.status === MessageStatus.RECALL) return false;
    return true;
  }

  private removeAtUserId(userId: number): void {
    const next: number[] = [];
    for (let i = 0; i < this.atUserIds.length; i++) {
      const id = this.atUserIds[i];
      if (id !== userId) next.push(id);
    }
    this.atUserIds = next;
    this.inputComposerEpoch++;
  }

  @Builder
  private AtChip(userId: number) {
    Row({ space: 6 }) {
      Text(this.atDisplayName(userId))
        .fontSize(12)
        .fontColor($r('app.color.tab_selected'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis });
      Button({ type: ButtonType.Circle, stateEffect: true }) {
        SymbolGlyph($r('sys.symbol.xmark'))
          .fontSize(12)
          .fontColor([$r('app.color.text_secondary')]);
      }
      .width(18)
      .height(18)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.removeAtUserId(userId);
      });
    }
    .padding({ left: 10, right: 8, top: 6, bottom: 6 })
    .backgroundColor($r('app.color.chat_screen_background'))
    .borderRadius(14);
  }
  private readonly refreshUserInfoCb: () => void = () => {
    
    void chatRepository.getChats().then((list: Chat[]) => {
      const cid = this.currentChatId;
      if (cid.length === 0) return;
      for (let i = 0; i < list.length; i++) {
        if (list[i].id === cid) {
          this.chat = list[i];
          break;
        }
      }
    });
  };
  private readonly locationPickListener = (e: emitter.EventData): void => {
    const data = e.data as Record<string, string>;
    const json = (data != null && data['contentJson'] != null) ? data['contentJson'] : '';
    if (json.length === 0) {
      return;
    }
    const opts: SendMessageOptions = {};
    const qm = this.quotingMessage;
    if (qm != null && qm.id > 0) {
      opts.quoteMessageId = qm.id;
      opts.quoteSnapshot = this.quoteSnapshotFromMessage(qm);
    }
    void chatRepository.sendLocationMessage(this.chat, json, opts).then(() => {
      this.quotingMessage = null;
      void saveChatDraft(this.chat.id, this.inputText);
      GlobalStateManager.notifyRefreshChats();
    });
  };

  
  private messagesTailRowKey(msgs: Message[]): string {
    for (let i = msgs.length - 1; i >= 0; i--) {
      const m = msgs[i];
      if (m.type === MessageType.TIP_TIME || m.type === MessageType.TIP_TEXT) {
        continue;
      }
      return `${m.id}_${m.tmpId ?? ''}_${m.sendTime}`;
    }
    return '';
  }

  private scrollToBottomChipText(): string {
    if (this.chatListNewWhileUpCount > 0 && this.resManager != null) {
      return this.resManager.getStringSync($r('app.string.chat_new_message_count').id)
        .replace('%d', String(this.chatListNewWhileUpCount));
    }
    if (this.resManager != null) {
      return this.resManager.getStringSync($r('app.string.chat_scroll_to_bottom').id);
    }
    return '';
  }

  private readonly ocrResultListener = (e: emitter.EventData): void => {
    try {
      const data = e.data as Record<string, string>;
      const text = (data != null && data['text'] != null) ? String(data['text']).trim() : '';
      if (text.length === 0) {
        return;
      }
      this.inputText = (this.inputText.length > 0 ? (this.inputText + '\n') : '') + text;
      void saveChatDraft(this.chat.id, this.inputText);
    } catch {
    }
  };

  private messageUpdateCb: () => void = () => {
    const chatId = this.currentChatId.length > 0 ? this.currentChatId : this.chat.id;
    if (!chatId || chatId.length === 0) {
      return;
    }
    chatRepository.getMessagesWithTimeTips(chatId).then((list: Message[]) => {
      const sid = getPendingScrollToMessageId();
      const applyList = (finalList: Message[]): void => {
        this.ignoreListReachStartUntil = Date.now() + 400;
        const prevLen = this.messages.length;
        const oldTail = this.messagesTailRowKey(this.messages);
        const wasAtBottom = this.isChatListAtBottom;
        this.messages = finalList;
        const newTail = this.messagesTailRowKey(finalList);
        if (!wasAtBottom && oldTail.length > 0 && newTail.length > 0 && newTail !== oldTail) {
          const delta = finalList.length - prevLen;
          this.chatListNewWhileUpCount += delta > 0 ? delta : 1;
        }
        if (sid > 0) {
          clearPendingScrollToMessageId();
          setTimeout(() => {
            this.scrollToMessageId(sid);
          }, 100);
        } else if (wasAtBottom && finalList.length > 0) {
          setTimeout(() => {
            this.scrollToBottom(false);
          }, 40);
        }
        this.hasMoreOlder = finalList.length >= CHAT_MESSAGE_PAGE_SIZE;
        this.toastNewFailedMessages();
      };
      if (sid > 0 && !this.chatListContainsRealMessageId(list, sid)) {
        void chatRepository.ensureMessageInList(chatId, sid).then(() => {
          chatRepository.getMessagesWithTimeTips(chatId).then((list2: Message[]) => {
            applyList(list2);
          });
        });
        return;
      }
      applyList(list);
    });
  };

  private toastNewFailedMessages(): void {
    if (this.resManager == null) return;
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (m.selfSend !== true) continue;
      if (m.status !== MessageStatus.FAILED) continue;
      const key = (m.tmpId != null && m.tmpId.length > 0) ? `t_${m.tmpId}` : `i_${m.id}`;
      if (this.failedToastKeySet.has(key)) continue;
      this.failedToastKeySet.add(key);
      try {
        
        this.getUIContext().getPromptAction().showToast({ message: this.resManager.getStringSync($r('app.string.status_failed').id).trim() });
      } catch {
      }
      
      return;
    }
  }

  private quoteLineText(q: QuoteMessageRef): string {
    if (!this.resManager) {
      return getContentPreview(q.type, q.content);
    }
    const name = q.sendNickName != null && q.sendNickName.length > 0 ? `${q.sendNickName}: ` : '';
    return name + getContentPreview(q.type, q.content);
  }

  
  private effectiveQuoteMessage(msg: Message): QuoteMessageRef | null {
    if (msg.quoteMessage != null && msg.quoteMessage.id > 0) {
      return msg.quoteMessage;
    }
    const qid = msg.quoteMessageId != null && msg.quoteMessageId > 0 ? msg.quoteMessageId : 0;
    if (qid <= 0) return null;
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (m != null && m.id === qid) {
        return this.quoteSnapshotFromMessage(m);
      }
    }
    return null;
  }

  private chatListContainsRealMessageId(list: Message[], targetId: number): boolean {
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      if (m.type === MessageType.TIP_TIME) {
        continue;
      }
      if (m.type === MessageType.TIP_TEXT) {
        continue;
      }
      if (m.id === targetId) {
        return true;
      }
    }
    return false;
  }

  private scrollToMessageId(targetId: number): void {
    let idx = -1;
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (m.type === MessageType.TIP_TIME || m.type === MessageType.TIP_TEXT) {
        continue;
      }
      if (m.id === targetId) {
        idx = i;
        break;
      }
    }
    if (idx >= 0) {
      this.isChatListAtBottom = false;
      this.listScroller.scrollToIndex(idx, true, ScrollAlign.CENTER);
      this.highlightMessageId = targetId;
      setTimeout(() => {
        this.highlightMessageId = 0;
      }, 2400);
    }
  }

  private scrollToMessageIdAlign(targetId: number, align: ScrollAlign): void {
    let idx = -1;
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (m.type === MessageType.TIP_TIME || m.type === MessageType.TIP_TEXT) {
        continue;
      }
      if (m.id === targetId) {
        idx = i;
        break;
      }
    }
    if (idx >= 0) {
      this.listScroller.scrollToIndex(idx, false, align);
    }
  }

  private getMessageDisplayText(msg: Message): string {
    if (msg.status === MessageStatus.RECALL) {
      if (this.resManager != null) {
        return this.resManager.getStringSync($r('app.string.msg_recall').id);
      }
      return getMessageTypeDesc(MessageType.RECALL);
    }
    const t = msg.type as number;
    if (t === MessageType.TEXT || t === MessageType.TIP_TIME || t === MessageType.TIP_TEXT || t === MessageType.SYSTEM_MESSAGE) {
      
      if (t === MessageType.TIP_TEXT && this.resManager != null) {
        const c = (msg.content ?? '').trim();
        if (c === '[recall_self]') return this.resManager.getStringSync($r('app.string.msg_recall_self').id);
        if (c === '[recall_other]') return this.resManager.getStringSync($r('app.string.msg_recall_other').id);
      }
      const raw = getContentPreview(t, msg.content || '');
      if ((t === MessageType.TIP_TEXT || t === MessageType.SYSTEM_MESSAGE) && raw.trim().startsWith('{')) {
        const uid = TokenManager.getUserId();
        return formatKeyedTipMessage(raw, this.resManager, uid);
      }
      
      if (t === MessageType.TEXT && raw.trim().startsWith('{') && this.resManager != null) {
        try {
          const o = JSON.parse(raw.trim()) as Record<string, string | object | undefined>;
          const k = (o['key'] as string) ?? '';
          if (k.startsWith('act.rtc.')) {
            return formatKeyedTipMessage(raw.trim(), this.resManager, TokenManager.getUserId());
          }
        } catch {
        }
      }
      return raw;
    }
    if (t === MessageType.LOCATION) {
      const lbl = displayLabelFromContent(msg.content ?? '');
      if (lbl.length > 0) {
        return lbl;
      }
      if (this.resManager) {
        return this.resManager.getStringSync($r('app.string.msg_location').id);
      }
      return getMessageTypeDesc(MessageType.LOCATION);
    }
    if (t === MessageType.ACT_RT_VOICE || t === MessageType.ACT_RT_VIDEO) {
      const raw = (msg.content ?? '').trim();
      if (raw.startsWith('{') && this.resManager != null) {
        const uid = TokenManager.getUserId();
        return formatKeyedTipMessage(raw, this.resManager, uid);
      }
      if (this.resManager != null) {
        return t === MessageType.ACT_RT_VIDEO ?
          this.resManager.getStringSync($r('app.string.video_call_title').id) :
          this.resManager.getStringSync($r('app.string.voice_call_title').id);
      }
      return getMessageTypeDesc(t as MessageType) || raw;
    }
    if (!this.resManager) return msg.content || '';
    if (t === MessageType.IMAGE) return this.resManager.getStringSync($r('app.string.msg_image').id);
    if (t === MessageType.AUDIO) return this.resManager.getStringSync($r('app.string.msg_audio').id);
    if (t === MessageType.VIDEO) return this.resManager.getStringSync($r('app.string.msg_video').id);
    if (t === MessageType.FILE) return this.resManager.getStringSync($r('app.string.msg_file').id);
    if (t === MessageType.USER_CARD) return this.resManager.getStringSync($r('app.string.msg_card').id);
    if (t === MessageType.GROUP_CARD) return this.resManager.getStringSync($r('app.string.msg_group_card').id);
    if (t === MessageType.STICKER) return this.resManager.getStringSync($r('app.string.msg_sticker').id);
    if (t === MessageType.MERGE_FORWARD) {
      return this.resManager.getStringSync($r('app.string.msg_merge_forward').id);
    }
    if (t === MessageType.RECALL) return this.resManager.getStringSync($r('app.string.msg_recall').id);
    return getMessageTypeDesc(t as MessageType) || msg.content || '';
  }

  private parseTipSegments(text: string): TipSegment[] {
    const out: TipSegment[] = [];
    const raw = (text ?? '');
    if (raw.length === 0) {
      out.push({ text: '', isUser: false, userId: 0 } as TipSegment);
      return out;
    }
    
    const re = /#\{([^:}]+):(\d+)\}/g;
    let last = 0;
    let m: RegExpExecArray | null;
    while ((m = re.exec(raw)) !== null) {
      const idx = m.index;
      if (idx > last) {
        out.push({ text: raw.substring(last, idx), isUser: false, userId: 0 } as TipSegment);
      }
      const name = m[1] ?? '';
      const uidStr = m[2] ?? '0';
      const uid = parseInt(uidStr, 10) || 0;
      out.push({ text: name, isUser: true, userId: uid } as TipSegment);
      last = idx + m[0].length;
    }
    if (last < raw.length) {
      out.push({ text: raw.substring(last), isUser: false, userId: 0 } as TipSegment);
    }
    if (out.length === 0) {
      out.push({ text: raw, isUser: false, userId: 0 } as TipSegment);
    }
    return out;
  }

  @Builder
  TipTextRow(msg: Message) {
    Row() {
      Row({ space: 0 }) {
        ForEach(this.parseTipSegments(this.getMessageDisplayText(msg)), (seg: TipSegment) => {
          if (!seg.isUser) {
            Text(seg.text)
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'));
          } else {
            Text(seg.text)
              .fontSize(12)
              .fontColor($r('app.color.tab_selected'))
              .onClick(() => {
                if (seg.userId > 0) {
                  try {
                    this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(seg.userId) } });
                  } catch {
                  }
                }
              });
          }
        }, (seg: TipSegment) => `${seg.isUser ? 'u' : 't'}_${seg.userId}_${seg.text}`);
      }
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .backgroundColor($r('app.color.chat_bubble_background'))
      .borderRadius(12);
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ top: 8, bottom: 8 });
  }

  @Builder
  private StatusIcon(status: number) {
    
    Stack() {
      if (status === MessageStatus.SENDING) {
        SymbolGlyph($r('sys.symbol.clock'))
          .fontSize(14)
          .fontColor([$r('app.color.text_tertiary')]);
      } else if (status === MessageStatus.FAILED) {
        SymbolGlyph($r('sys.symbol.exclamationmark_circle_fill'))
          .fontSize(14)
          .fontColor([$r('app.color.error')]);
      } else if (status === MessageStatus.READED) {
        
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(12)
          .fontColor([$r('app.color.tab_selected')])
          .translate({ x: 0, y: 0 });
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(12)
          .fontColor([$r('app.color.tab_selected')])
          .translate({ x: 6, y: 0 });
      } else if (status === MessageStatus.DELIVERED || status === MessageStatus.PENDING) {
        
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(12)
          .fontColor([$r('app.color.text_tertiary')]);
      }
    }
    
    .width(BoxImDimens.Icon.xxl)
    .height(BoxImDimens.Icon.sm);
  }

  
  private receiptReadCountLine(msg: Message): string {
    if (this.resManager == null) {
      return '';
    }
    const cnt = msg.readedCount ?? 0;
    return this.resManager.getStringSync($r('app.string.msg_receipt_read_count').id).replace('%d', String(cnt));
  }

  
  private isGroupReceiptOk(msg: Message): boolean {
    const r = msg.receiptOk as boolean | number | undefined;
    return r === true || r === 1;
  }

  
  private shouldShowDeliveryStatusIcon(msg: Message): boolean {
    if (!msg.selfSend) {
      return false;
    }
    if (this.chat.type !== ChatType.GROUP) {
      return true;
    }
    return msg.status === MessageStatus.SENDING || msg.status === MessageStatus.FAILED;
  }

  
  private hasSelfMessageStatusRow(msg: Message): boolean {
    if (!msg.selfSend) {
      return false;
    }
    if (msg.receipt === true && this.chat.type === ChatType.GROUP) {
      return true;
    }
    return this.shouldShowDeliveryStatusIcon(msg);
  }

  private copyString(text: string): void {
    if (text.length === 0) {
      return;
    }
    try {
      const d = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      pasteboard.getSystemPasteboard().setData(d);
    } catch (_) {
    }
  }

  private copyFromMessage(msg: Message): void {
    if (msg.type === MessageType.TEXT) {
      this.copyString(msg.content ?? '');
      return;
    }
    if (msg.type === MessageType.IMAGE) {
      this.copyString(parseImageUrl(msg.content ?? ''));
    }
  }

  
  private async onGroupVideoCallTap(): Promise<void> {
    await this.startGroupCallFlow('video');
  }

  private async startGroupCallFlow(mode: string): Promise<void> {
    if (this.chat.type !== ChatType.GROUP) {
      return;
    }
    const gid = this.chat.targetId;
    const modeStr = mode === 'voice' ? 'voice' : 'video';
    try {
      const inf = await getGroupCallInfoApi(gid);
      if (!isApiSuccess(inf) || !inf.data) {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
        return;
      }
      if (inf.data.isChating === true) {
        const res = await this.getUIContext().getPromptAction().showDialog({
          title: $r('app.string.group_video_call'),
          message: $r('app.string.group_call_join_confirm'),
          buttons: [
            { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
            { text: $r('app.string.accept'), color: $r('app.color.tab_selected') }
          ]
        });
        if (res.index !== 1) {
          return;
        }
        const jr = await rtcGroupJoinApi(gid);
        if (!isApiSuccess(jr)) {
          await this.getUIContext().getPromptAction().showToast({ message: jr.message ?? '' });
          return;
        }
        try {
          this.getUIContext().getRouter().pushUrl({
            url: Routes.GROUP_CALL,
            params: {
              fromJoin: '1',
              groupId: String(gid),
              groupName: encodeURIComponent(this.chat.showName ?? ''),
              mode: modeStr
            }
          });
        } catch {
        }
        return;
      }
      try {
        this.getUIContext().getRouter().pushUrl({
          url: Routes.GROUP_CALL,
          params: {
            isHost: '1',
            groupId: String(gid),
            groupName: encodeURIComponent(this.chat.showName ?? ''),
            mode: modeStr
          }
        });
      } catch {
      }
    } catch (_) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
      } catch {
      }
    }
  }

  
  private async onActRtcRecordTap(msg: Message): Promise<void> {
    if (this.isMultiSelectMode) {
      return;
    }
    const isVideo = msg.type === MessageType.ACT_RT_VIDEO;
    const mode: 'voice' | 'video' = isVideo ? 'video' : 'voice';
    if (this.chat.type === ChatType.PRIVATE) {
      const uid = this.chat.targetId;
      if (uid <= 0) {
        return;
      }
      try {
        this.getUIContext().getRouter().pushUrl({
          url: Routes.PRIVATE_CALL,
          params: {
            userId: uid,
            userName: this.chat.showName ?? '',
            avatar: (this.chat.headImage ?? ''),
            mode: mode
          }
        });
      } catch {
      }
      return;
    }
    if (this.chat.type === ChatType.GROUP) {
      await this.startGroupCallFlow(mode);
    }
  }

  
  private buildToolPanelItems(): IToolItem[] {
    const out: IToolItem[] = [];
    out.push({
      id: 'file',
      title: $r('app.string.pick_file'),
      symbol: $r('sys.symbol.doc'),
      onTap: (): void => { void this.pickAndSendFile(); }
    });
    out.push({
      id: 'image',
      title: $r('app.string.pick_image'),
      symbol: $r('sys.symbol.picture'),
      onTap: (): void => { void this.pickAndSendImage(); }
    });
    out.push({
      id: 'video',
      title: $r('app.string.pick_video'),
      symbol: $r('sys.symbol.video'),
      onTap: (): void => { void this.pickAndSendVideo(); }
    });
    if (this.chat.type !== ChatType.GROUP) {
      out.push({
        id: 'voice_file',
        title: $r('app.string.pick_voice_file'),
        symbol: $r('sys.symbol.music_note_list'),
        onTap: (): void => { void this.pickAndSendVoiceFile(); }
      });
    }
    out.push({
      id: 'location',
      title: $r('app.string.location_picker'),
      symbol: $r('sys.symbol.local'),
      onTap: (): void => {
        try {
          this.getUIContext().getRouter().pushUrl({ url: Routes.LOCATION_PICKER, params: { pick: '1' } });
        } catch {
        }
      }
    });
    if (this.chat.type === ChatType.PRIVATE) {
      out.push({
        id: 'rtc_voice',
        title: $r('app.string.voice_call_title'),
        symbol: $r('sys.symbol.phone'),
        onTap: (): void => {
          RtcCallManager.startCallLegacy(createPrivateCallLegacyParams(
            this.chat.targetId,
            this.chat.showName ?? '',
            this.chat.headImage ?? null,
            'voice'
          ));
        }
      });
      out.push({
        id: 'rtc_video',
        title: $r('app.string.video_call_title'),
        symbol: $r('sys.symbol.video'),
        onTap: (): void => {
          RtcCallManager.startCallLegacy(createPrivateCallLegacyParams(
            this.chat.targetId,
            this.chat.showName ?? '',
            this.chat.headImage ?? null,
            'video'
          ));
        }
      });
    } else if (this.chat.type === ChatType.GROUP) {
      out.push({
        id: 'rtc_group_video',
        title: $r('app.string.chat_tool_multi_party_call'),
        symbol: $r('sys.symbol.video'),
        onTap: (): void => { void this.onGroupVideoCallTap(); }
      });
      out.push({
        id: 'receipt',
        title: $r('app.string.chat_receipt_message'),
        symbol: $r('sys.symbol.checkmark_circle'),
        selected: this.isReceipt,
        onTap: (): void => { this.isReceipt = !this.isReceipt; }
      });
    }
    return out;
  }

  @Builder
  ToolItem(title: Resource, symbol: Resource, onTap: () => void, selected: boolean = false) {
    Column() {
      Stack() {
        SymbolGlyph(symbol)
          .fontSize(24)
          .fontColor([selected ? $r('app.color.tab_selected') : $r('app.color.text_primary')]);
      }
      .width(52)
      .height(52)
      .backgroundColor(selected ? $r('app.color.chat_bubble_background') : $r('app.color.background_white'))
      .borderRadius(14)
      .onClick(onTap);

      Text(title)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 6 });
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center);
  }

  private async showMessageActions(msg: Message): Promise<void> {
    if (this.isMultiSelectMode) {
      return;
    }
    const key = this.messageKey(msg);
    if (key.length === 0) return;
    this.menuMessageKey = key;
    this.showMessageMenu = true;
    try {
      this.menuFavorited = msg.id > 0 ? await isMessageFavorited(this.chat.id, msg.id) : false;
    } catch (_) {
      this.menuFavorited = false;
    }
  }

  private hideMessageMenu(): void {
    this.showMessageMenu = false;
    this.menuMessageKey = '';
  }

  private currentMenuMessage(): Message | null {
    const key = (this.menuMessageKey ?? '').trim();
    if (key.length === 0) return null;
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (this.messageKey(m) === key) return m;
    }
    return null;
  }

  private buildMessageMenuItems(msg: Message): IMessageMenuItem[] {
    const out: IMessageMenuItem[] = [];

    
    const favoriteSupported = msg.id > 0 && (msg.type === MessageType.TEXT
      || msg.type === MessageType.IMAGE
      || msg.type === MessageType.VIDEO
      || msg.type === MessageType.FILE
      || msg.type === MessageType.USER_CARD
      || msg.type === MessageType.GROUP_CARD
      || msg.type === MessageType.LOCATION);
    if (favoriteSupported) {
      out.push({
        id: 'favorite',
        title: this.menuFavorited ? $r('app.string.msg_action_unfavorite') : $r('app.string.msg_action_favorite'),
        symbol: $r('sys.symbol.star'),
        onTap: () => {
          void toggleFavoriteMessage({ id: this.chat.id }, msg).then((fav: boolean) => {
            this.menuFavorited = fav;
            this.hideMessageMenu();
          });
        }
      });
    }

    if (msg.type === MessageType.TEXT || msg.type === MessageType.LOCATION) {
      out.push({
        id: 'copy',
        title: $r('app.string.msg_action_copy'),
        symbol: $r('sys.symbol.doc'),
        onTap: () => {
          this.copyFromMessage(msg);
          this.hideMessageMenu();
        }
      });
    }

    
    if (msg.type === MessageType.TEXT) {
      if (this.translatedTextMap.has(msg.id)) {
        out.push({
          id: 'translate_clear',
          title: $r('app.string.msg_action_translate_clear'),
          symbol: $r('sys.symbol.xmark'),
          onTap: () => {
            this.translatedTextMap.delete(msg.id);
            this.translatedLangNameMap.delete(msg.id);
            this.translatedTextMap = new Map(this.translatedTextMap);
            this.translatedLangNameMap = new Map(this.translatedLangNameMap);
            this.hideMessageMenu();
          }
        });
      }
      out.push({
        id: 'translate',
        title: $r('app.string.msg_action_translate'),
        symbol: $r('sys.symbol.arrow_left_arrow_right'),
        onTap: () => {
          this.translatePickingMessageId = msg.id;
          this.translatePickerOpen = true;
          this.hideMessageMenu();
        }
      });
    }

    
    if (msg.type === MessageType.IMAGE) {
      out.push({
        id: 'ocr',
        title: $r('app.string.msg_action_ocr'),
        symbol: $r('sys.symbol.magnifyingglass'),
        onTap: () => {
          void (async (): Promise<void> => {
            try {
              const url = parseImageUrl(msg.content ?? '');
              if (url.length === 0) {
                return;
              }
              
              const ocrModule = await import('../../core/common/media/OcrUtils');
              const text = await ocrModule.ocrTextFromImageUrl(url);
              try {
                this.getUIContext().getRouter().pushUrl({ url: Routes.OCR_RESULT, params: { text: encodeURIComponent(text) } });
              } catch {
              }
            } catch (_e) {
              try {
                await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.placeholder_page_hint') });
              } catch {
              }
            }
          })();
          this.hideMessageMenu();
        }
      });
    }

    out.push({
      id: 'quote',
      title: $r('app.string.msg_action_quote'),
      symbol: $r('sys.symbol.chevron_backward'),
      onTap: () => {
        this.quotingMessage = msg;
        this.hideMessageMenu();
      }
    });

    out.push({
      id: 'forward',
      title: $r('app.string.msg_action_forward'),
      symbol: $r('sys.symbol.arrowshape_turn_up_right'),
      onTap: () => {
        try {
          this.getUIContext().getRouter().pushUrl({
            url: Routes.CONTACT_SELECTOR,
            params: {
              forwardType: String(msg.type),
              forwardContent: encodeURIComponent(msg.content ?? ''),
              forwardBatch: '0'
            }
          });
        } catch (_) {
        }
        this.hideMessageMenu();
      }
    });

    
    out.push({
      id: 'multi_select',
      title: $r('app.string.msg_action_multi_select'),
      symbol: $r('sys.symbol.checkmark_square'),
      onTap: () => {
        this.enterMultiSelectMode(msg);
        this.hideMessageMenu();
      }
    });

    
    if (msg.quoteMessage != null && msg.quoteMessage.status !== MessageStatus.RECALL) {
      out.push({
        id: 'locate_quote',
        title: $r('app.string.msg_action_locate_quote'),
        symbol: $r('sys.symbol.scope'),
        onTap: () => {
          this.scrollToMessageId(msg.quoteMessage!.id);
          this.hideMessageMenu();
        }
      });
    }

    
    if (msg.type === MessageType.AUDIO) {
      out.push({
        id: 'voice_transcribe',
        title: $r('app.string.msg_action_voice_transcribe'),
        symbol: $r('sys.symbol.waveform'),
        onTap: () => {
          void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.placeholder_page_hint') });
          this.hideMessageMenu();
        }
      });
      out.push({
        id: 'voice_copy_text',
        title: $r('app.string.msg_action_voice_copy_text'),
        symbol: $r('sys.symbol.ellipsis_message_1'),
        onTap: () => {
          void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.placeholder_page_hint') });
          this.hideMessageMenu();
        }
      });
    }

    if (msg.selfSend && msg.id > 0) {
      out.push({
        id: 'recall',
        title: $r('app.string.msg_action_recall'),
        symbol: $r('sys.symbol.arrow_counterclockwise'),
        onTap: () => {
          
          if (msg.type === MessageType.TEXT && msg.content != null && msg.content.trim().length > 0) {
            this.recallReeditMap.set(msg.id, msg.content);
            this.recallReeditMap = new Map(this.recallReeditMap);
          }
          void chatRepository.recallMessage(this.chat, msg.id);
          this.hideMessageMenu();
        }
      });
    }

    
    if (msg.type === MessageType.FILE) {
      out.push({
        id: 'download',
        title: $r('app.string.msg_action_download'),
        symbol: $r('sys.symbol.local'),
        onTap: () => {
          void (async (): Promise<void> => {
            try {
              const parsed = parseFilePayload(msg.content ?? '');
              if (parsed.url.length === 0) return;
              const ext = getFileExtFromDisplayName(parsed.name);
              const local = await ensureRemoteMediaCached(parsed.url, 'file', ext);
              if (local == null || local.length === 0) return;
              const ok = await openCachedFileWithSystemApp(local);
              if (!ok) {
                await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_open_failed') });
              }
            } catch (_) {
              try {
                await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_download_failed') });
              } catch {
              }
            }
          })();
          this.hideMessageMenu();
        }
      });
    }

    out.push({
      id: 'delete',
      title: $r('app.string.msg_action_delete'),
      symbol: $r('sys.symbol.trash'),
      danger: true,
      onTap: () => {
        if (msg.id > 0) {
          void chatRepository.deleteLocalMessage(this.chat.id, msg.id);
        }
        this.hideMessageMenu();
      }
    });

    return out;
  }

  private enterMultiSelectMode(initialMessage: Message): void {
    this.isMultiSelectMode = true;
    this.inputMode = InputMode.None;
    this.blurInput();
    const key = this.messageKey(initialMessage);
    this.selectedMessageKeys = key.length > 0 ? [key] : [];
  }

  private exitMultiSelectMode(): void {
    this.isMultiSelectMode = false;
    this.selectedMessageKeys = [];
  }

  private isMessageSelectedKey(key: string): boolean {
    return this.selectedMessageKeys.indexOf(key) >= 0;
  }

  private toggleMessageSelectionKey(key: string): void {
    if (key.length === 0) return;
    const next: string[] = [];
    let found = false;
    for (let i = 0; i < this.selectedMessageKeys.length; i++) {
      const cur = this.selectedMessageKeys[i];
      if (cur === key) {
        found = true;
      } else {
        next.push(cur);
      }
    }
    if (!found) {
      next.push(key);
    }
    this.selectedMessageKeys = next;
  }

  private selectedMessagesInOrder(): Message[] {
    const picked: Message[] = [];
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (this.isMessageSelectedKey(this.messageKey(m))) {
        picked.push(m);
      }
    }
    return picked;
  }

  private addAtUserId(id: number): void {
    if (id <= 0) {
      return;
    }
    const next: number[] = [];
    for (let i = 0; i < this.atUserIds.length; i++) {
      next.push(this.atUserIds[i]);
    }
    if (next.indexOf(id) < 0) {
      next.push(id);
    }
    this.atUserIds = [...next];
    this.inputComposerEpoch++;
  }

  
  private createAtText(): string {
    if (this.chat.type !== ChatType.GROUP || this.atUserIds.length === 0) {
      return '';
    }
    let out = '';
    for (let i = 0; i < this.atUserIds.length; i++) {
      const id = this.atUserIds[i];
      if (id === -1) {
        const allLabel = this.resManager != null ?
          this.resManager.getStringSync($r('app.string.chat_at_all').id) : '@全体成员';
        out += ` ${allLabel}`;
      } else {
        const mem = this.groupMemberMap.get(id) ?? null;
        const nm = mem != null ? getGroupMemberDisplayName(mem).trim() : '';
        if (nm.length > 0) {
          out += ` @${nm}`;
        }
      }
    }
    return out;
  }

  private openForwardSelectorForSelected(): void {
    const ids: number[] = [];
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (m.id <= 0) continue;
      if (this.isMessageSelectedKey(this.messageKey(m))) ids.push(m.id);
    }
    if (ids.length === 0) return;
    try {
      this.getUIContext().getRouter().pushUrl({
        url: Routes.CONTACT_SELECTOR,
        params: {
          sourceChatId: this.chat.id,
          forwardMessageIds: ids.join(','),
          forwardBatch: '1'
        }
      });
    } catch {
    }
    this.exitMultiSelectMode();
  }

  private mergeForwardItemHeadImage(m: Message): string {
    if (m.selfSend) {
      return (TokenManager.getHeadImageThumb() ?? '').trim();
    }
    const sa = (m.senderAvatar ?? '').trim();
    if (sa.length > 0) {
      return sa;
    }
    if (this.chat.type === ChatType.GROUP) {
      const mem = this.groupMemberMap.get(m.sendId) ?? null;
      return (mem != null ? (mem.headImage ?? '').trim() : '');
    }
    return (this.chat.headImage ?? '').trim();
  }

  private buildMergeForwardPayload(msgs: Message[]): string {
    const title = this.chat.showName ?? this.getChatTitleFallback();
    const items: IMergeForwardItem[] = [];
    for (let i = 0; i < msgs.length; i++) {
      const m = msgs[i];
      const nm = (m.senderName ?? '').trim();
      const disp = m.selfSend
        ? ((TokenManager.getNickName() ?? TokenManager.getUserName() ?? '').trim())
        : (nm.length > 0 ? nm : this.resolvedIncomingDisplayName(m));
      const it: IMergeForwardItem = {
        id: m.id,
        sendId: m.sendId,
        type: m.type,
        sendNickName: disp.length > 0 ? disp : String(m.sendId),
        sendHeadImage: this.mergeForwardItemHeadImage(m),
        content: m.content ?? '',
        sendTime: m.sendTime
      };
      items.push(it);
    }
    const payload: IMergeForwardPayload = {
      title: title,
      messages: items,
      chatType: this.chat.type
    };
    return JSON.stringify(payload);
  }

  private openMergeForwardSelectorForSelected(): void {
    const msgs = this.selectedMessagesInOrder();
    if (msgs.length === 0) return;
    const payload = this.buildMergeForwardPayload(msgs);
    try {
      this.getUIContext().getRouter().pushUrl({
        url: Routes.CONTACT_SELECTOR,
        params: {
          forwardType: String(MessageType.MERGE_FORWARD),
          forwardContent: encodeURIComponent(payload),
          forwardBatch: '1'
        }
      });
    } catch {
    }
    this.exitMultiSelectMode();
  }

  
  private parseMergeForwardPayload(raw: string): IMergeForwardPayload | null {
    const s = (raw ?? '').trim();
    if (s.length === 0) {
      return null;
    }
    try {
      const o = JSON.parse(s) as Record<string, Object>;
      const title = String(o['title'] ?? '');
      const chatType = String(o['chatType'] ?? '');
      const rawMsgs = o['messages'];
      const messages: IMergeForwardItem[] = [];
      if (rawMsgs !== undefined && rawMsgs !== null && Array.isArray(rawMsgs)) {
        const arr = rawMsgs as Object[];
        for (let i = 0; i < arr.length; i++) {
          const row = arr[i] as Record<string, Object>;
          messages.push({
            id: Number(row['id'] ?? 0) || 0,
            sendId: Number(row['sendId'] ?? 0) || 0,
            type: Number(row['type'] ?? 0) || 0,
            sendNickName: String(row['sendNickName'] ?? ''),
            sendHeadImage: String(row['sendHeadImage'] ?? ''),
            content: String(row['content'] ?? ''),
            sendTime: Number(row['sendTime'] ?? 0) || 0
          });
        }
      }
      return { title: title, messages: messages, chatType: chatType };
    } catch {
      return null;
    }
  }

  private mergeForwardPreviewItemsForBubble(msg: Message): IMergeForwardItem[] {
    const p = this.parseMergeForwardPayload(msg.content ?? '');
    if (p == null) {
      return [];
    }
    const out: IMergeForwardItem[] = [];
    const lim = p.messages.length > 3 ? 3 : p.messages.length;
    for (let i = 0; i < lim; i++) {
      out.push(p.messages[i]);
    }
    return out;
  }

  private mergeForwardTotalCount(msg: Message): number {
    const p = this.parseMergeForwardPayload(msg.content ?? '');
    return p != null ? p.messages.length : 0;
  }

  private mergeForwardTitleForBubble(msg: Message): string {
    const p = this.parseMergeForwardPayload(msg.content ?? '');
    if (p != null && (p.title ?? '').trim().length > 0) {
      return (p.title ?? '').trim();
    }
    if (this.resManager != null) {
      return this.resManager.getStringSync($r('app.string.merge_forward').id);
    }
    return getMessageTypeDesc(MessageType.MERGE_FORWARD);
  }

  private mergeForwardCountSubtitleForBubble(msg: Message): string {
    const n = this.mergeForwardTotalCount(msg);
    if (this.resManager != null) {
      const a = this.resManager.getStringSync($r('app.string.merge_message_count_a').id);
      const b = this.resManager.getStringSync($r('app.string.merge_message_count_b').id);
      return `${a}${n}${b}`;
    }
    return String(n);
  }

  
  private quoteBodyPreviewLine(q: QuoteMessageRef): string {
    if (q.type === MessageType.TEXT) {
      const raw = getContentPreview(MessageType.TEXT, q.content ?? '');
      if (raw.length <= 50) {
        return raw;
      }
      return `${raw.substring(0, 50)}…`;
    }
    return getContentPreview(q.type, q.content ?? '');
  }

  
  private menuPopupItems(msg: Message): IMessageMenuItem[] {
    const all = this.buildMessageMenuItems(msg);
    const head: IMessageMenuItem[] = [];
    let del: IMessageMenuItem | null = null;
    for (let i = 0; i < all.length; i++) {
      const it = all[i];
      if (it.id === 'delete') {
        del = it;
      } else {
        head.push(it);
      }
    }
    const out: IMessageMenuItem[] = [];
    for (let j = 0; j < head.length; j++) {
      out.push(head[j]);
    }
    if (del != null) {
      out.push(del);
    }
    return out;
  }

  @Builder
  MessageMenuPopup(msg: Message) {
    
    Column() {
      Scroll() {
        Grid() {
          ForEach(this.menuPopupItems(msg), (it: IMessageMenuItem) => {
            GridItem() {
              Column({ space: 3 }) {
                SymbolGlyph(it.symbol)
                  .fontSize(19)
                  .fontColor([it.id === 'delete' ? $r('app.color.error') : $r('app.color.popup_menu_text')]);
                Text(it.title)
                  .fontSize(9)
                  .fontColor(it.id === 'delete' ? $r('app.color.error') : $r('app.color.popup_menu_text'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis });
              }
              .width('100%')
              .height(45)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .onClick(() => { it.onTap(); });
            }
          }, (it: IMessageMenuItem) => it.id);
        }
        .columnsTemplate('1fr 1fr 1fr 1fr 1fr')
        .rowsGap(3)
        .columnsGap(3)
        .width('100%')
        .padding({ left: 10, right: 10, top: 10, bottom: 10 });
      }
      .scrollBar(BarState.Auto)
      .constraintSize({ maxHeight: 45 * 2 + 3 + 20 });
    }
    .width(240)
    .backgroundColor($r('app.color.popup_menu_background'))
    .borderRadius(10);
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) this.resManager = ctxObj.resourceManager;
    }
    this.switchToChat(this.chat);
    
    void this.ensureStickerAlbums();
    void ensureChatDraftsLoaded().then(() => {
      this.inputText = getChatDraftSync(this.chat.id);
    });
    const picks = takePendingAtUserIds();
    if (picks.length > 0) {
      const next: number[] = [];
      for (let i = 0; i < this.atUserIds.length; i++) next.push(this.atUserIds[i]);
      for (let k = 0; k < picks.length; k++) {
        const atPick = picks[k];
        if (atPick === -1) {
          if (next.indexOf(-1) < 0) next.push(-1);
          continue;
        }
        if (atPick <= 0) continue;
        if (next.indexOf(atPick) < 0) {
          next.push(atPick);
        }
      }
      this.atUserIds = [...next];
      this.inputComposerEpoch++;
    }
    emitter.on(String(LOCATION_PICK_SEND_EVENT_ID), this.locationPickListener);
    emitter.on(String(OCR_RESULT_SEND_EVENT_ID), this.ocrResultListener);
    GlobalStateManager.addRefreshUserInfoListener(this.refreshUserInfoCb);
    setPlayStateCallback((msgId: number, playing: boolean) => {
      this.playingMsgId = playing ? msgId : 0;
    });
    this.playingMsgId = getPlayingMessageId();
  }

  aboutToDisappear(): void {
    setPlayStateCallback(null);
    
    void stopVoicePlayback();
    emitter.off(String(LOCATION_PICK_SEND_EVENT_ID), this.locationPickListener);
    emitter.off(String(OCR_RESULT_SEND_EVENT_ID), this.ocrResultListener);
    GlobalStateManager.removeRefreshUserInfoListener(this.refreshUserInfoCb);
    void saveChatDraft(this.chat.id, this.inputText);
    if (this.currentChatId.length > 0) {
      chatRepository.unregisterChatMessageListener(this.currentChatId, this.messageUpdateCb);
    }
    if (chatRepository.setActiveChatId) {
      chatRepository.setActiveChatId(null);
    }
    if (this.draftDebounceTimerId >= 0) {
      clearTimeout(this.draftDebounceTimerId);
      this.draftDebounceTimerId = -1;
    }
  }

  private onChatPropChanged(): void {
    this.switchToChat(this.chat);
  }

  private switchToChat(c: Chat): void {
    const nextId = (c != null && c.id != null) ? String(c.id) : '';
    if (nextId.length === 0) {
      return;
    }
    if (this.currentChatId === nextId && this.messages.length > 0) {
      const pendingId = getPendingScrollToMessageId();
      if (pendingId <= 0) {
        return;
      }
      void chatRepository.ensureMessageInList(nextId, pendingId).then(() => {
        chatRepository.getMessagesWithTimeTips(nextId).then((list: Message[]) => {
          this.messages = list;
          this.hasMoreOlder = list.length >= CHAT_MESSAGE_PAGE_SIZE;
          clearPendingScrollToMessageId();
          setTimeout(() => {
            this.scrollToMessageId(pendingId);
          }, 100);
        });
      });
      return;
    }
    
    if (this.currentChatId.length > 0 && this.currentChatId !== nextId) {
      chatRepository.unregisterChatMessageListener(this.currentChatId, this.messageUpdateCb);
    }
    this.currentChatId = nextId;
    this.hasMoreOlder = true;
    this.loadingOlder = false;
    this.quotingMessage = null;
    this.isMultiSelectMode = false;
    this.selectedMessageKeys = [];
    if (chatRepository.setActiveChatId) {
      chatRepository.setActiveChatId(nextId);
    }
    chatRepository.openChat(c);
    if (c.type === ChatType.GROUP) {
      void this.ensureGroupMembersForChat(c);
    } else {
      this.groupMemberMap = new Map();
      this.groupMembersLoadedForChatId = '';
    }
    chatRepository.registerChatMessageListener(nextId, this.messageUpdateCb);
    chatRepository.getMessagesWithTimeTips(nextId).then((list: Message[]) => {
      const sid = getPendingScrollToMessageId();
      const finish = (finalList: Message[]): void => {
        this.ignoreListReachStartUntil = Date.now() + 600;
        this.messages = finalList;
        this.hasMoreOlder = finalList.length >= CHAT_MESSAGE_PAGE_SIZE;
        if (sid > 0) {
          this.isChatListAtBottom = false;
          clearPendingScrollToMessageId();
          setTimeout(() => {
            this.scrollToMessageId(sid);
          }, 100);
        } else {
          this.isChatListAtBottom = true;
          this.chatListNewWhileUpCount = 0;
          setTimeout(() => {
            this.scrollToBottom(false);
          }, 60);
        }
      };
      if (sid > 0 && !this.chatListContainsRealMessageId(list, sid)) {
        void chatRepository.ensureMessageInList(nextId, sid).then(() => {
          chatRepository.getMessagesWithTimeTips(nextId).then((list2: Message[]) => {
            finish(list2);
          });
        });
        return;
      }
      if (sid <= 0) {
        this.isChatListAtBottom = true;
        this.chatListNewWhileUpCount = 0;
      }
      finish(list);
    }).catch(() => {
      
      this.messages = [];
      this.hasMoreOlder = false;
      this.isChatListAtBottom = true;
      this.chatListNewWhileUpCount = 0;
    });
  }

  private async ensureGroupMembersForChat(c: Chat): Promise<void> {
    if (c.type !== ChatType.GROUP) return;
    if (this.groupMembersLoadedForChatId === c.id && this.groupMemberMap.size > 0) return;
    try {
      
      try {
        const gd = await getGroupDetailApi(c.targetId);
        if (isApiSuccess(gd) && gd.data) {
          this.groupOwnerId = gd.data.ownerId ?? 0;
        } else {
          this.groupOwnerId = 0;
        }
      } catch {
        this.groupOwnerId = 0;
      }
      const res = await getGroupMembersApi(c.targetId);
      if (isApiSuccess(res) && res.data) {
        const m = new Map<number, GroupMemberResponse>();
        for (let i = 0; i < res.data.length; i++) {
          const it = res.data[i];
          if (it.userId > 0) m.set(it.userId, it);
        }
        this.groupMemberMap = m;
        this.groupMembersLoadedForChatId = c.id;
      }
    } catch {
    }
  }

  private quoteSnapshotFromMessage(msg: Message): QuoteMessageRef {
    const name = msg.selfSend
      ? ((TokenManager.getNickName() ?? TokenManager.getUserName() ?? '').trim())
      : this.resolvedIncomingDisplayName(msg);
    return {
      id: msg.id,
      sendId: msg.sendId,
      sendNickName: name.length > 0 ? name : null,
      content: msg.content ?? '',
      type: msg.type,
      status: msg.status
    };
  }

  sendMessage(): void {
    const text = this.inputText.trim();
    if (!this.chat.id) {
      return;
    }
    
    if (text.length === 0 && this.atUserIds.length === 0) {
      return;
    }
    const opts: SendMessageOptions = {};
    const qm = this.quotingMessage;
    if (qm != null && qm.id > 0) {
      opts.quoteMessageId = qm.id;
      opts.quoteSnapshot = this.quoteSnapshotFromMessage(qm);
    }
    if (this.atUserIds.length > 0) {
      opts.atUserIds = this.atUserIds.slice();
    }
    const useReceipt = this.chat.type === ChatType.GROUP && this.isReceipt;
    if (useReceipt) {
      opts.receipt = true;
    }
    const receiptPrefix = useReceipt && this.resManager != null ?
      this.resManager.getStringSync($r('app.string.chat_receipt_prefix').id) : '';
    const atText = this.createAtText();
    let contentToSend = receiptPrefix + text + atText;
    if (contentToSend.trim().length === 0) {
      contentToSend = ' ';
    }
    chatRepository.sendMessage(this.chat, contentToSend, opts).then(() => {
      this.inputText = '';
      this.quotingMessage = null;
      this.atUserIds = [];
      this.isReceipt = false;
      void saveChatDraft(this.chat.id, '');
      GlobalStateManager.notifyRefreshChats();
    });
  }

  private buildStickerSendOptions(): SendMessageOptions {
    const opts: SendMessageOptions = {};
    const qm = this.quotingMessage;
    if (qm != null && qm.id > 0) {
      opts.quoteMessageId = qm.id;
      opts.quoteSnapshot = this.quoteSnapshotFromMessage(qm);
    }
    if (this.atUserIds.length > 0) {
      opts.atUserIds = this.atUserIds.slice();
    }
    if (this.chat.type === ChatType.GROUP && this.isReceipt) {
      opts.receipt = true;
    }
    return opts;
  }

  private blurInput(): void {
    try {
      const ui = this.getUIContext();
      const fc = ui.getFocusController();
      fc.clearFocus();
    } catch (_) {
    }
  }

  private onBlankTap(): void {
    
    this.blurInput();
    if (this.inputMode === InputMode.Emoji || this.inputMode === InputMode.Tools) {
      this.inputMode = InputMode.None;
    }
    
    this.consumePendingAtPicks();
  }

  private onInputBarFocus(): void {
    if (this.inputMode === InputMode.Emoji || this.inputMode === InputMode.Tools) {
      this.inputMode = InputMode.None;
    }
    
    this.consumePendingAtPicks();
    
    setTimeout(() => {
      this.scrollToBottom(true);
    }, 120);
  }

  
  private consumePendingAtPicks(): void {
    if (this.chat.type !== ChatType.GROUP) return;
    const picks = takePendingAtUserIds();
    if (picks.length === 0) return;
    const next: number[] = [];
    for (let i = 0; i < this.atUserIds.length; i++) next.push(this.atUserIds[i]);
    for (let k = 0; k < picks.length; k++) {
      const atPick = picks[k];
      if (atPick === -1) {
        if (next.indexOf(-1) < 0) next.push(-1);
        continue;
      }
      if (atPick <= 0) continue;
      if (next.indexOf(atPick) < 0) {
        next.push(atPick);
      }
    }
    this.atUserIds = [...next];
    this.inputComposerEpoch++;
  }

  onPageShow(): void {
    
    this.consumePendingAtPicks();
  }

  private scrollToBottom(animated: boolean): void {
    if (this.messages.length === 0) {
      this.isChatListAtBottom = true;
      this.chatListNewWhileUpCount = 0;
      return;
    }
    this.isChatListAtBottom = true;
    this.chatListNewWhileUpCount = 0;
    const idx = this.messages.length - 1;
    try {
      this.listScroller.scrollToIndex(idx, animated, ScrollAlign.END);
    } catch {
    }
  }

  private onChatListScrollIndex(firstIndex: number, lastIndex: number): void {
    const n = this.messages.length;
    if (n <= 0) {
      this.isChatListAtBottom = true;
      this.chatListNewWhileUpCount = 0;
      return;
    }
    if (lastIndex >= n - 1) {
      this.isChatListAtBottom = true;
      this.chatListNewWhileUpCount = 0;
    } else {
      this.isChatListAtBottom = false;
    }
  }

  private async ensureCustomStickers(): Promise<void> {
    if (this.customStickersLoaded) {
      return;
    }
    this.customStickersLoading = true;
    const res = await getCustomStickersApi();
    this.customStickersLoading = false;
    if (isApiSuccess(res) && res.data) {
      this.customStickers = res.data;
    } else {
      this.customStickers = [];
    }
    this.customStickersLoaded = true;
  }

  private albumKey(id: number): string {
    return `album_${id}`;
  }

  private async ensureStickerAlbums(): Promise<void> {
    if (this.stickerAlbumsLoaded) return;
    this.stickerAlbumsLoading = true;
    const res = await getStickerAlbumsApi();
    this.stickerAlbumsLoading = false;
    if (isApiSuccess(res) && res.data) {
      this.stickerAlbums = res.data;
    } else {
      this.stickerAlbums = [];
    }
    this.stickerAlbumsLoaded = true;
  }

  private async ensureAlbumStickers(albumId: number): Promise<void> {
    const k = this.albumKey(albumId);
    if (this.stickerMap.has(k)) return;
    this.stickerLoadingMap.set(k, true);
    const res = await getStickersByAlbumApi(albumId);
    this.stickerLoadingMap.set(k, false);
    if (isApiSuccess(res) && res.data) {
      this.stickerMap.set(k, res.data);
    } else {
      this.stickerMap.set(k, []);
    }
  }

  private stickersForSelected(): StickerDto[] {
    const tab = this.stickerSelectedTab;
    if (!tab.startsWith('album_')) return [];
    return this.stickerMap.get(tab) ?? [];
  }

  private stickersLoadingForSelected(): boolean {
    const tab = this.stickerSelectedTab;
    if (!tab.startsWith('album_')) return false;
    return this.stickerLoadingMap.get(tab) === true;
  }

  private selectedAlbumIdNumber(): number {
    const tab = this.stickerSelectedTab;
    if (!tab.startsWith('album_')) return 0;
    const s = tab.replace('album_', '');
    const n = parseInt(s, 10);
    return isNaN(n) ? 0 : n;
  }

  private stickerThumbUrl(st: StickerDto): string {
    if (st.thumbUrl != null && st.thumbUrl.length > 0) return st.thumbUrl;
    return st.imageUrl ?? '';
  }

  private async sendStickerFromDto(d: CustomStickerDto): Promise<void> {
    if (!this.chat.id) {
      return;
    }
    const payload: IStickerJsonContent = {
      id: d.id,
      stickerId: d.stickerId != null ? d.stickerId : d.id,
      albumId: d.albumId != null ? d.albumId : 0,
      name: d.name != null ? d.name : '',
      imageUrl: d.imageUrl != null ? d.imageUrl : '',
      thumbUrl: (d.thumbUrl != null && d.thumbUrl.length > 0) ? d.thumbUrl : (d.imageUrl ?? ''),
      width: d.width != null ? d.width : 0,
      height: d.height != null ? d.height : 0
    };
    const json = JSON.stringify(payload);
    const opts = this.buildStickerSendOptions();
    await chatRepository.sendStickerMessage(this.chat, json, opts);
    this.quotingMessage = null;
    this.isReceipt = false;
    GlobalStateManager.notifyRefreshChats();
  }

  private async sendStickerFromSticker(d: StickerDto, albumId: number): Promise<void> {
    if (!this.chat.id) {
      return;
    }
    const payload: IStickerJsonContent = {
      id: d.id,
      stickerId: d.id,
      albumId: albumId,
      name: d.name != null ? d.name : '',
      imageUrl: d.imageUrl != null ? d.imageUrl : '',
      thumbUrl: (d.thumbUrl != null && d.thumbUrl.length > 0) ? d.thumbUrl : (d.imageUrl ?? ''),
      width: d.width != null ? d.width : 0,
      height: d.height != null ? d.height : 0
    };
    const json = JSON.stringify(payload);
    const opts = this.buildStickerSendOptions();
    await chatRepository.sendStickerMessage(this.chat, json, opts);
    this.quotingMessage = null;
    this.isReceipt = false;
    GlobalStateManager.notifyRefreshChats();
  }

  private getChatTitleFallback(): string {
    if (!this.resManager) return '';
    return this.chat.type === ChatType.GROUP
      ? this.resManager.getStringSync($r('app.string.chat_group').id)
      : this.resManager.getStringSync($r('app.string.chat_private').id);
  }

  private getOldestRealSendTime(): number | null {
    for (let i = 0; i < this.messages.length; i++) {
      const m = this.messages[i];
      if (m.type !== MessageType.TIP_TIME && m.type !== MessageType.TIP_TEXT) {
        return m.sendTime;
      }
    }
    return null;
  }

  private async loadOlder(): Promise<void> {
    if (this.loadingOlder) {
      return;
    }
    const anchorId = (() => {
      for (let i = 0; i < this.messages.length; i++) {
        const m = this.messages[i];
        if (m.type === MessageType.TIP_TIME || m.type === MessageType.TIP_TEXT) continue;
        return m.id;
      }
      return 0;
    })();
    const t = this.getOldestRealSendTime();
    if (t == null) {
      return;
    }
    this.loadingOlder = true;
    const n = await chatRepository.loadOlderMessagesBefore(this.chat.id, t);
    if (n < CHAT_MESSAGE_PAGE_SIZE) {
      this.hasMoreOlder = false;
    }
    this.loadingOlder = false;
    if (anchorId > 0) {
      
      setTimeout(() => {
        this.scrollToMessageIdAlign(anchorId, ScrollAlign.START);
      }, 80);
    }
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

  
  private openMergeForwardDetail(msg: Message): void {
    if (msg.type !== MessageType.MERGE_FORWARD) {
      return;
    }
    const raw = (msg.content ?? '').trim();
    if (raw.length === 0) {
      try {
        void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
      } catch {
      }
      return;
    }
    const now = Date.now();
    if (now - this.lastMergeForwardOpenAt < 400) {
      return;
    }
    this.lastMergeForwardOpenAt = now;
    try {
      this.getUIContext().getRouter().pushUrl({
        url: Routes.CHAT_MERGE_FORWARD,
        params: { mergeData: encodeURIComponent(raw) }
      });
    } catch {
      try {
        void this.getUIContext().getPromptAction().showToast({ message: $r('app.string.load_failed') });
      } catch {
      }
    }
  }

  private async onRichMediaBubbleClick(msg: Message): Promise<void> {
    if (msg.type === MessageType.ACT_RT_VOICE || msg.type === MessageType.ACT_RT_VIDEO) {
      await this.onActRtcRecordTap(msg);
      return;
    }
    if (!msg.content || msg.content.length === 0) {
      return;
    }
    if (msg.type === MessageType.MERGE_FORWARD) {
      this.openMergeForwardDetail(msg);
      return;
    }
    if (msg.type === MessageType.LOCATION) {
      try {
        this.getUIContext().getRouter().pushUrl({
          url: Routes.LOCATION_PICKER,
          params: { content: encodeURIComponent(msg.content) }
        });
      } catch {
      }
      return;
    }
    if (msg.type === MessageType.VIDEO) {
      const u = parseVideoUrl(msg.content);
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
      return;
    }
    if (msg.type === MessageType.AUDIO) {
      if (this.playingMsgId === msg.id) {
        await stopVoicePlayback();
        return;
      }
      const u = parseAudioUrl(msg.content);
      if (u.length === 0) {
        return;
      }
      const fromUrl = voiceExtFromUrl(u);
      const tryExts: string[] = [];
      if (fromUrl.length > 0) {
        tryExts.push(fromUrl);
      }
      const fallbacks = ['aac', 'mp3', 'm4a', 'amr', 'wav', 'ogg'];
      for (let i = 0; i < fallbacks.length; i++) {
        if (tryExts.indexOf(fallbacks[i]) < 0) {
          tryExts.push(fallbacks[i]);
        }
      }
      let local: string | null = null;
      for (let j = 0; j < tryExts.length; j++) {
        local = await ensureRemoteMediaCached(u, 'voice', tryExts[j]);
        if (local != null) {
          break;
        }
      }
      if (local == null) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_download_failed') });
        } catch {
        }
        return;
      }
      try {
        await playVoiceFromPath(local, msg.id);
      } catch (_e) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_play_failed') });
        } catch {
        }
      }
      return;
    }
    if (msg.type === MessageType.USER_CARD) {
      const card = parseUserCardContent(msg.content);
      if (card.userId != null && card.userId > 0) {
        try {
          this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(card.userId) } });
        } catch {
        }
      }
      return;
    }
    if (msg.type === MessageType.GROUP_CARD) {
      const card = parseGroupCardContent(msg.content);
      const exp = card.token?.expiredIn ?? 0;
      if (exp > 0 && exp < Date.now()) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_group_card_expired') });
        } catch {
        }
        return;
      }
      if (card.groupId != null && card.groupId > 0) {
        GlobalStateManager.emitOpenGroupInfoRequest({ groupId: card.groupId, fromChat: true });
      }
      return;
    }
    if (msg.type === MessageType.FILE) {
      const parsed = parseFilePayload(msg.content);
      if (parsed.url.length === 0) {
        return;
      }
      const ext = getFileExtFromDisplayName(parsed.name.length > 0 ? parsed.name : 'file.bin');
      const local = await ensureRemoteMediaCached(parsed.url, 'file', ext);
      if (local == null) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_download_failed') });
        } catch {
        }
        return;
      }
      const ok = await openCachedFileWithSystemApp(local);
      if (!ok) {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_media_open_failed') });
        } catch {
        }
      }
    }
  }

  private resolveFsPath(uri: string): string {
    let p = uri.trim();
    if (p.startsWith('file://')) {
      p = p.substring('file://'.length);
    }
    return p;
  }

  private statPicked(uri: string): PickedFileStat {
    const p = this.resolveFsPath(uri);
    try {
      const st = fs.statSync(p);
      const parts = p.split('/');
      const name = parts.length > 0 ? parts[parts.length - 1] : 'file';
      return new PickedFileStat(name, st.size);
    } catch (_e) {
      return new PickedFileStat('file', 0);
    }
  }

  private async pickAndSendImage(): Promise<void> {
    try {
      const opt: photoAccessHelper.PhotoSelectOptions = {
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      };
      const view = new photoAccessHelper.PhotoViewPicker();
      const res = await view.select(opt);
      if (res != null && res.photoUris != null && res.photoUris.length > 0) {
        await chatRepository.sendImageMessage(this.chat, res.photoUris[0]);
        GlobalStateManager.notifyRefreshChats();
      }
    } catch (_) {
    }
  }

  
  private async pickAndSendVideo(): Promise<void> {
    try {
      const doc = new picker.DocumentViewPicker();
      const opt = new picker.DocumentSelectOptions();
      opt.maxSelectNumber = 1;
      const res = await doc.select(opt);
      if (res != null && res.length > 0) {
        await chatRepository.sendVideoMessage(this.chat, res[0]);
        GlobalStateManager.notifyRefreshChats();
      }
    } catch (_) {
    }
  }

  
  private async pickAndSendFile(): Promise<void> {
    try {
      const doc = new picker.DocumentViewPicker();
      const opt = new picker.DocumentSelectOptions();
      opt.maxSelectNumber = 1;
      const res = await doc.select(opt);
      if (res != null && res.length > 0) {
        const uri = res[0];
        const st = this.statPicked(uri);
        await chatRepository.sendFileMessage(this.chat, uri, st.name, st.size);
        GlobalStateManager.notifyRefreshChats();
      }
    } catch (_) {
    }
  }

  
  private async pickAndSendVoiceFile(): Promise<void> {
    try {
      const doc = new picker.DocumentViewPicker();
      const opt = new picker.DocumentSelectOptions();
      opt.maxSelectNumber = 1;
      const res = await doc.select(opt);
      if (res != null && res.length > 0) {
        const uri = res[0];
        const st = this.statPicked(uri);
        const dur = Math.max(1, Math.min(600, Math.round(st.size / 32000)));
        await chatRepository.sendAudioMessage(this.chat, uri, dur);
        GlobalStateManager.notifyRefreshChats();
      }
    } catch (_) {
    }
  }

  private async beginVoiceRecord(): Promise<void> {
    try {
      await startVoiceRecording();
      this.voiceRecording = true;
      this.voiceRecordSec = 0;
      if (this.voiceTimerId >= 0) {
        clearInterval(this.voiceTimerId);
      }
      const tid = setInterval(() => {
        if (!this.voiceRecording) {
          return;
        }
        this.voiceRecordSec++;
        if (this.voiceRecordSec >= 60) {
          
          void this.endVoiceRecord();
        }
      }, 1000);
      this.voiceTimerId = typeof tid === 'number' ? tid : -1;
    } catch (_e) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_voice_record_failed') });
      } catch {
      }
      this.voiceRecording = false;
    }
  }

  private async endVoiceRecord(): Promise<void> {
    this.voiceRecording = false;
    if (this.voiceTimerId >= 0) {
      clearInterval(this.voiceTimerId);
      this.voiceTimerId = -1;
    }
    let r: VoiceStopResult;
    try {
      r = await stopVoiceRecording();
    } catch (_e) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_voice_record_failed') });
      } catch {
      }
      return;
    }
    if (r === 'none') {
      return;
    }
    if (r === 'short') {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.voice_too_short') });
      } catch {
      }
      return;
    }
    await chatRepository.sendAudioMessage(this.chat, r.fileUri, r.durationSec);
    GlobalStateManager.notifyRefreshChats();
  }

  private async cancelVoiceRecord(): Promise<void> {
    this.voiceRecording = false;
    if (this.voiceTimerId >= 0) {
      clearInterval(this.voiceTimerId);
      this.voiceTimerId = -1;
    }
    await cancelVoiceRecording();
  }

  private resolvedNavTitle(): string {
    const t = (this.chat.showName ?? '').trim();
    return t.length > 0 ? t : this.getChatTitleFallback();
  }

  
  private multiSelectNavTitle(): string {
    if (this.resManager == null) {
      return String(this.selectedMessageKeys.length);
    }
    const s = this.resManager.getStringSync($r('app.string.chat_selected_count').id);
    return s.replace('%d', String(this.selectedMessageKeys.length));
  }

  private messageRowBackground(msg: Message): ResourceColor {
    if (this.highlightMessageId > 0 && msg.id === this.highlightMessageId) {
      return $r('app.color.message_locate_highlight');
    }
    if (this.isMultiSelectMode && this.selectableInMultiSelectMode(msg) &&
      this.isMessageSelectedKey(this.messageKey(msg))) {
      return $r('app.color.message_multi_select_selected');
    }
    return Color.Transparent;
  }

  
  private multiSelectCircleTopPadVp(): number {
    const anchor = BoxImDimens.Button.heightMd;
    const circle = BoxImDimens.Icon.md;
    const d = anchor - circle;
    return d > 0 ? d / 2 : 0;
  }

  private multiDeleteConfirmMessage(count: number): string {
    if (this.resManager != null) {
      const s = this.resManager.getStringSync($r('app.string.chat_delete_selected_confirm').id);
      return s.replace('%d', String(count));
    }
    return String(count);
  }

  private async confirmAndDeleteSelectedMessages(): Promise<void> {
    const msgs = this.selectedMessagesInOrder().filter((m: Message) => m.id > 0);
    if (msgs.length === 0) {
      return;
    }
    try {
      const res = await this.getUIContext().getPromptAction().showDialog({
        title: $r('app.string.msg_action_delete'),
        message: this.multiDeleteConfirmMessage(msgs.length),
        buttons: [
          { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
          { text: $r('app.string.confirm'), color: $r('app.color.error') }
        ]
      });
      if (res.index !== 1) {
        return;
      }
    } catch {
      return;
    }
    for (let i = 0; i < msgs.length; i++) {
      await chatRepository.deleteLocalMessage(this.chat.id, msgs[i].id);
    }
    this.exitMultiSelectMode();
  }

  @Builder
  MultiSelectBottomBar() {
    Column() {
      Row() {
        Column() {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(22)
            .fontColor([$r('app.color.text_tertiary')]);
          Text($r('app.string.cancel'))
            .fontSize(11)
            .fontColor($r('app.color.text_tertiary'))
            .margin({ top: BoxImDimens.Spacing.xs })
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .onClick(() => {
          this.exitMultiSelectMode();
        });

        Column() {
          SymbolGlyph($r('sys.symbol.arrowshape_turn_up_right'))
            .fontSize(22)
            .fontColor([this.selectedMessageKeys.length > 0 ? $r('app.color.tab_selected') : $r('app.color.text_tertiary')]);
          Text($r('app.string.msg_action_forward'))
            .fontSize(11)
            .fontColor(this.selectedMessageKeys.length > 0 ? $r('app.color.tab_selected') : $r('app.color.text_tertiary'))
            .margin({ top: BoxImDimens.Spacing.xs })
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .onClick(() => {
          if (this.selectedMessageKeys.length > 0) {
            this.openForwardSelectorForSelected();
          }
        });

        Column() {
          SymbolGlyph($r('sys.symbol.square_grid_2x2'))
            .fontSize(22)
            .fontColor([this.selectedMessageKeys.length > 0 ? $r('app.color.tab_selected') : $r('app.color.text_tertiary')]);
          Text($r('app.string.merge_forward'))
            .fontSize(11)
            .fontColor(this.selectedMessageKeys.length > 0 ? $r('app.color.tab_selected') : $r('app.color.text_tertiary'))
            .margin({ top: BoxImDimens.Spacing.xs })
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .onClick(() => {
          if (this.selectedMessageKeys.length > 0) {
            this.openMergeForwardSelectorForSelected();
          }
        });

        Column() {
          SymbolGlyph($r('sys.symbol.trash'))
            .fontSize(22)
            .fontColor([this.selectedMessageKeys.length > 0 ? $r('app.color.error') : $r('app.color.text_tertiary')]);
          Text($r('app.string.msg_action_delete'))
            .fontSize(11)
            .fontColor(this.selectedMessageKeys.length > 0 ? $r('app.color.error') : $r('app.color.text_tertiary'))
            .margin({ top: BoxImDimens.Spacing.xs })
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .onClick(() => {
          if (this.selectedMessageKeys.length > 0) {
            void this.confirmAndDeleteSelectedMessages();
          }
        });
      }
      .width('100%')
      .padding({
        top: BoxImDimens.Spacing.sm,
        bottom: BoxImDimens.Spacing.md,
        left: BoxImDimens.Spacing.lg,
        right: BoxImDimens.Spacing.lg
      });
    }
    .width('100%')
    .backgroundColor($r('app.color.background_white'))
    .border({
      width: { top: 0.5 },
      color: $r('app.color.divider')
    });
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        Column() {
          List({ space: 4, scroller: this.listScroller }) {
            ForEach(this.messages, (msg: Message) => {
              ListItem() {
                if (msg.type === MessageType.TIP_TIME
                  || msg.type === MessageType.TIP_TEXT
                  || msg.type === MessageType.SYSTEM_MESSAGE
                  || msg.status === MessageStatus.RECALL) {
                  this.TipTextRow(msg);
                } else {
                  this.MessageRow(msg);
                }
              }
            }, (msg: Message) => String(msg.id) + (msg.tmpId ?? '') + msg.sendTime);
          }
          .layoutWeight(1)
          .width('100%')
          .backgroundColor($r('app.color.chat_screen_background'))
          .scrollBar(BarState.Off)
          .onReachStart(() => {
            if (Date.now() < this.ignoreListReachStartUntil) {
              return;
            }
            if (!this.hasMoreOlder || this.loadingOlder) {
              return;
            }
            void this.loadOlder();
          })
          .onReachEnd(() => {
            this.isChatListAtBottom = true;
            this.chatListNewWhileUpCount = 0;
          })
          .onScrollIndex((first: number, last: number) => {
            this.onChatListScrollIndex(first, last);
          })
          .onClick(() => {
            this.onBlankTap();
          });

          if (!this.isMultiSelectMode && !this.isChatListAtBottom) {
            Row() {
              Button({ type: ButtonType.Normal }) {
                Row({ space: 4 }) {
                  SymbolGlyph($r('sys.symbol.chevron_down'))
                    .fontSize(16)
                    .fontColor([$r('app.color.badge_text')]);
                  Text(this.scrollToBottomChipText())
                    .fontSize(12)
                    .fontColor($r('app.color.badge_text'));
                }
                .padding({
                  left: BoxImDimens.Spacing.md,
                  right: BoxImDimens.Spacing.md,
                  top: BoxImDimens.Spacing.sm,
                  bottom: BoxImDimens.Spacing.sm
                });
              }
              .backgroundColor($r('app.color.tab_selected'))
              .borderRadius(BoxImDimens.Radius.lg)
              .onClick(() => {
                this.scrollToBottom(true);
              });
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
            .padding({ top: BoxImDimens.Spacing.sm, bottom: BoxImDimens.Spacing.md });
          }
        }
        .layoutWeight(1)
        .width('100%');

        if (!this.isMultiSelectMode) {
        
        if (this.quotingMessage != null && this.quotingMessage.id > 0) {
          Row({ space: 10 }) {
            Row()
              .width(3)
              .height(28)
              .backgroundColor($r('app.color.tab_selected'))
              .borderRadius(2);

            Column({ space: 2 }) {
              Text($r('app.string.msg_action_quote'))
                .fontSize(11)
                .fontColor($r('app.color.text_tertiary'));
              Text(this.quoteLineText(this.quoteSnapshotFromMessage(this.quotingMessage)))
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start);

            Button({ type: ButtonType.Circle, stateEffect: true }) {
              SymbolGlyph($r('sys.symbol.xmark'))
                .fontSize(18)
                .fontColor([$r('app.color.text_secondary')]);
            }
            .width(32)
            .height(32)
            .backgroundColor(Color.Transparent)
            .onClick(() => { this.quotingMessage = null; });
          }
          .width('100%')
          .height(44)
          .padding({ left: 12, right: 12 })
          .alignItems(VerticalAlign.Center)
          .backgroundColor($r('app.color.background_white'))
          .border({
            width: { top: 0.5, bottom: 0.5 },
            color: $r('app.color.divider')
          });
        }

        if (this.chat.type === ChatType.GROUP && this.atUserIds.length > 0) {
          
          Scroll() {
            Row({ space: BoxImDimens.Spacing.sm }) {
              ForEach(this.atUserIds, (uid: number) => {
                this.AtChip(uid);
              }, (uid: number) => String(uid));
            }
            .justifyContent(FlexAlign.Start)
            .padding({
              left: BoxImDimens.Spacing.md,
              right: BoxImDimens.Spacing.md,
              top: BoxImDimens.Spacing.sm,
              bottom: BoxImDimens.Spacing.sm
            });
          }
          .key(`at_scroll_${this.inputComposerEpoch}_${this.atUserIds.join(',')}`)
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Auto)
          .edgeEffect(EdgeEffect.Spring)
          .width('100%')
          .constraintSize({
            minHeight: BoxImDimens.Button.heightMd + BoxImDimens.Spacing.sm + BoxImDimens.Spacing.sm
          })
          .align(Alignment.TopStart)
          .backgroundColor($r('app.color.background_white'))
          .border({
            width: { bottom: 0.5 },
            color: $r('app.color.divider')
          });
        }

        Row() {
        
        Button({ type: ButtonType.Circle, stateEffect: true }) {
          Image(this.inputMode === InputMode.Voice ? $r('app.media.ic_input_keyboard') : $r('app.media.ic_input_voice'))
            .width(24)
            .height(24)
            .fillColor($r('app.color.text_primary'));
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          if (this.inputMode === InputMode.Voice) {
            void this.cancelVoiceRecord();
            this.inputMode = InputMode.None;
          } else {
            this.blurInput();
            this.inputMode = InputMode.Voice;
          }
        });
        if (this.inputMode === InputMode.Voice) {
          Column() {
            Text(this.voiceRecording
              ? (this.voiceWillCancel ? $r('app.string.voice_release_cancel') : $r('app.string.voice_recording'))
              : $r('app.string.voice_hold_hint'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'));
            if (this.voiceRecording) {
              Text(`${this.voiceRecordSec}s`)
                .fontSize(12)
                .fontColor($r('app.color.text_tertiary'))
                .margin({ top: 2 });
              
              Text(this.voiceWillCancel ? $r('app.string.voice_release_cancel') : $r('app.string.voice_slide_up_cancel'))
                .fontSize(11)
                .fontColor(this.voiceWillCancel ? $r('app.color.error') : $r('app.color.text_tertiary'))
                .margin({ top: 2 });
            }
          }
          .width('100%')
          .height(40)
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .margin({ left: 8, right: 8 })
          .backgroundColor($r('app.color.chat_bubble_background'))
          .borderRadius(4)
          .onTouch((e: TouchEvent) => {
            
            if (!this.voiceTrackActive) {
              if (e.type === TouchType.Down && e.touches && e.touches.length > 0) {
                this.voiceStartY = e.touches[0].y;
              }
              return;
            }
            if (e.touches == null || e.touches.length === 0) {
              return;
            }
            const y = e.touches[0].y;
            
            this.voiceWillCancel = (this.voiceStartY - y) > 80;
          })
          .gesture(
            
            LongPressGesture({ repeat: false, duration: 120 })
              .onAction(() => {
                this.voiceWillCancel = false;
                this.voiceTrackActive = true;
                void this.beginVoiceRecord();
              })
              .onActionEnd(() => {
                if (this.voiceWillCancel) {
                  void this.cancelVoiceRecord();
                } else {
                  void this.endVoiceRecord();
                }
                this.voiceWillCancel = false;
                this.voiceTrackActive = false;
              })
              .onActionCancel(() => {
                void this.cancelVoiceRecord();
                this.voiceWillCancel = false;
                this.voiceTrackActive = false;
              })
          );
        } else {
          TextInput({
            placeholder: (this.chat.type === ChatType.GROUP && this.isReceipt)
              ? $r('app.string.input_message_receipt')
              : $r('app.string.input_message'),
            text: this.inputText
          })
            .onChange((v: string) => {
              this.inputText = v;
              if (this.draftDebounceTimerId >= 0) {
                clearTimeout(this.draftDebounceTimerId);
                this.draftDebounceTimerId = -1;
              }
              const tid = setTimeout(() => {
                this.draftDebounceTimerId = -1;
                void saveChatDraft(this.chat.id, this.inputText);
                GlobalStateManager.notifyRefreshChats();
              }, 300);
              this.draftDebounceTimerId = typeof tid === 'number' ? tid : -1;
            })
            .layoutWeight(1)
            .height(40)
            .backgroundColor($r('app.color.chat_bubble_background'))
            .borderRadius(8)
            .padding({ left: 10, right: 10 })
            .margin({ left: 4, right: 4 })
            .onFocus(() => {
              this.onInputBarFocus();
            });
        }
        
        if (this.chat.type === ChatType.GROUP) {
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.at'))
              .fontSize(22)
              .fontColor([$r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({
              url: Routes.GROUP_MEMBERS,
              params: { groupId: this.chat.targetId, pickAt: '1', ownerId: this.groupOwnerId }
            });
          });
        }
        
        Button({ type: ButtonType.Circle, stateEffect: true }) {
          Image($r('app.media.ic_input_emoji'))
            .width(24)
            .height(24)
            .fillColor(this.inputMode === InputMode.Emoji ? $r('app.color.tab_selected') : $r('app.color.text_primary'));
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          if (this.inputMode === InputMode.Emoji) {
            this.inputMode = InputMode.None;
          } else {
            this.blurInput();
            this.inputMode = InputMode.Emoji;
          }
        });
        
        if (this.inputText.trim().length > 0 || this.atUserIds.length > 0) {
          Button({ type: ButtonType.Normal }) {
            Text($r('app.string.send'))
              .fontSize(14)
              .fontColor($r('app.color.badge_text'));
          }
          .height(36)
          .padding({ left: 14, right: 14 })
          .backgroundColor($r('app.color.tab_selected'))
          .borderRadius(8)
          .onClick(() => {
            this.sendMessage();
          });
        } else {
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.plus'))
              .fontSize(22)
              .fontColor([this.inputMode === InputMode.Tools ? $r('app.color.tab_selected') : $r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            if (this.inputMode === InputMode.Tools) {
              this.inputMode = InputMode.None;
            } else {
              this.blurInput();
              this.inputMode = InputMode.Tools;
            }
          });
        }
      }
      .key(`input_row_${this.inputComposerEpoch}_${this.atUserIds.length}_${this.inputText.length}`)
      .width('100%')
      .padding({ left: 8, right: 8, top: 6, bottom: 6 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor($r('app.color.background_white'))
      
      .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM]);

        if (this.inputMode === InputMode.Emoji) {
        Column() {
          
          Row({ space: 12 }) {
            Button({ type: ButtonType.Circle, stateEffect: true }) {
              SymbolGlyph($r('sys.symbol.magnifyingglass'))
                .fontSize(18)
                .fontColor([this.stickerSelectedTab === 'default' ? $r('app.color.tab_selected') : $r('app.color.text_secondary')]);
            }
            .width(36)
            .height(36)
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              
              this.stickerSelectedTab = 'default';
            });

            Button({ type: ButtonType.Circle, stateEffect: true }) {
              SymbolGlyph($r('sys.symbol.face_smiling'))
                .fontSize(18)
                .fontColor([this.stickerSelectedTab === 'default' ? $r('app.color.tab_selected') : $r('app.color.text_secondary')]);
            }
            .width(36)
            .height(36)
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.stickerSelectedTab = 'default';
            });

            Button({ type: ButtonType.Circle, stateEffect: true }) {
              SymbolGlyph($r('sys.symbol.heart'))
                .fontSize(18)
                .fontColor([this.stickerSelectedTab === 'custom' ? $r('app.color.tab_selected') : $r('app.color.text_secondary')]);
            }
            .width(36)
            .height(36)
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.stickerSelectedTab = 'custom';
              void this.ensureCustomStickers();
            });

            
            Scroll() {
              Row({ space: 10 }) {
                ForEach(this.stickerAlbums, (a: StickerAlbumDto) => {
                  Button({ type: ButtonType.Circle, stateEffect: true }) {
                    if (a.logoUrl != null && a.logoUrl.length > 0) {
                      Image(a.logoUrl)
                        .width(24)
                        .height(24)
                        .borderRadius(12)
                        .objectFit(ImageFit.Cover);
                    } else {
                      SymbolGlyph($r('sys.symbol.square_grid_2x2'))
                        .fontSize(18)
                        .fontColor([$r('app.color.text_secondary')]);
                    }
                  }
                  .width(32)
                  .height(32)
                  .backgroundColor(Color.Transparent)
                  .onClick(() => {
                    const key = this.albumKey(a.id);
                    this.stickerSelectedTab = key;
                    void this.ensureAlbumStickers(a.id);
                  });
                }, (a: StickerAlbumDto) => String(a.id));
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .layoutWeight(1)
            .height(32);

            Button({ type: ButtonType.Circle, stateEffect: true }) {
              SymbolGlyph($r('sys.symbol.xmark'))
                .fontSize(18)
                .fontColor([$r('app.color.text_secondary')]);
            }
            .width(32)
            .height(32)
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.inputMode = InputMode.None;
            });
          }
          .width('100%')
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor($r('app.color.background_white'));

          if (this.stickerSelectedTab === 'default') {
            Scroll() {
              Grid() {
                ForEach(CHAT_EMOJI_PALETTE, (emo: string) => {
                  GridItem() {
                    Text(emo)
                      .fontSize(24)
                      .textAlign(TextAlign.Center)
                      .width('100%')
                      .onClick(() => {
                        this.inputText = this.inputText + emo;
                      });
                  }
                }, (emo: string) => emo);
              }
              .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr 1fr')
              .rowsGap(10)
              .columnsGap(6)
              .width('100%')
              .padding({ left: 12, right: 12, top: 8, bottom: 8 });
            }
            .scrollable(ScrollDirection.Vertical)
            .scrollBar(BarState.Auto)
            .height(200)
            .width('100%');
          } else if (this.stickerSelectedTab === 'custom') {
            if (this.customStickersLoading) {
              Row() {
                Text($r('app.string.chat_emoji_custom_loading'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_tertiary'));
              }
              .width('100%')
              .height(180)
              .justifyContent(FlexAlign.Center);
            } else if (this.customStickers.length === 0) {
              Row() {
                Text($r('app.string.chat_emoji_custom_empty'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_tertiary'));
              }
              .width('100%')
              .height(180)
              .justifyContent(FlexAlign.Center);
            } else {
              Scroll() {
                Grid() {
                  ForEach(this.customStickers, (st: CustomStickerDto) => {
                    GridItem() {
                      Image((st.thumbUrl != null && st.thumbUrl.length > 0) ? st.thumbUrl : (st.imageUrl ?? ''))
                        .width(56)
                        .height(56)
                        .objectFit(ImageFit.Contain)
                        .onClick(() => {
                          void this.sendStickerFromDto(st);
                        });
                    }
                  }, (st: CustomStickerDto) => String(st.id));
                }
                .columnsTemplate('1fr 1fr 1fr 1fr')
                .rowsGap(10)
                .columnsGap(6)
                .width('100%')
                .padding({ left: 12, right: 12, top: 8, bottom: 8 });
              }
              .scrollable(ScrollDirection.Vertical)
              .scrollBar(BarState.Auto)
              .height(200)
              .width('100%');
            }
          } else {
            if (this.stickersLoadingForSelected()) {
              Row() {
                Text($r('app.string.chat_emoji_custom_loading'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_tertiary'));
              }
              .width('100%')
              .height(180)
              .justifyContent(FlexAlign.Center);
            } else if (this.stickersForSelected().length === 0) {
              Row() {
                Text($r('app.string.chat_emoji_custom_empty'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_tertiary'));
              }
              .width('100%')
              .height(180)
              .justifyContent(FlexAlign.Center);
            } else {
              Scroll() {
                Grid() {
                  ForEach(this.stickersForSelected(), (st: StickerDto) => {
                    GridItem() {
                      Image(this.stickerThumbUrl(st))
                        .width(56)
                        .height(56)
                        .objectFit(ImageFit.Contain)
                        .onClick(() => {
                          void this.sendStickerFromSticker(st, this.selectedAlbumIdNumber());
                        });
                    }
                  }, (st: StickerDto) => String(st.id));
                }
                .columnsTemplate('1fr 1fr 1fr 1fr')
                .rowsGap(10)
                .columnsGap(6)
                .width('100%')
                .padding({ left: 12, right: 12, top: 8, bottom: 8 });
              }
              .scrollable(ScrollDirection.Vertical)
              .scrollBar(BarState.Auto)
              .height(200)
              .width('100%');
            }
          }
        }
        .height(248)
        .width('100%')
        .backgroundColor($r('app.color.chat_tools_panel_background'));
        } else if (this.inputMode === InputMode.Tools) {
        Scroll() {
          Grid() {
            ForEach(this.buildToolPanelItems(), (it: IToolItem) => {
              GridItem() {
                this.ToolItem(it.title, it.symbol, it.onTap, it.selected === true);
              }
            }, (it: IToolItem) => it.id);
          }
          .columnsTemplate('1fr 1fr 1fr 1fr')
          .rowsGap(10)
          .columnsGap(6)
          .width('100%')
          .padding({ left: 12, right: 12, top: 12, bottom: 12 });
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Auto)
        .height(248)
        .width('100%')
        .backgroundColor($r('app.color.chat_tools_panel_background'));
        }
        }
      }
      
      .padding({ top: 48 })
      .width('100%')
      .height('100%');

      
      SubPageNavBar({
        titleOverride: this.isMultiSelectMode ? this.multiSelectNavTitle() : this.resolvedNavTitle(),
        onBack: () => {
          if (this.isMultiSelectMode) {
            this.exitMultiSelectMode();
          } else {
            this.onBack();
          }
        },
        showTrailingMore: !this.isMultiSelectMode,
        onTrailingMoreClick: () => {
          this.onOpenChatInfo();
        }
      })
        .align(Alignment.TopStart)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP]);

      if (this.isMultiSelectMode) {
        
        Column() {
          this.MultiSelectBottomBar();
        }
          .width('100%')
          .align(Alignment.BottomStart)
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM]);
      }

      if (this.translatePickerOpen) {
        Column() {
          Row() {
            Text($r('app.string.msg_translate_pick_target'))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .layoutWeight(1);
            Button($r('app.string.cancel'))
              .backgroundColor(Color.Transparent)
              .onClick(() => {
                this.translatePickerOpen = false;
                this.translatePickingMessageId = 0;
              });
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 12, bottom: 8 });

          List() {
            ForEach(this.translateTargets(), (t: ITranslateTarget) => {
              ListItem() {
                Row() {
                  Text(t.title)
                    .fontSize(16)
                    .layoutWeight(1);
                }
                .width('100%')
                .padding(14)
                .onClick(() => {
                  const mid = this.translatePickingMessageId;
                  this.translatePickerOpen = false;
                  this.translatePickingMessageId = 0;
                  void this.runTranslateForMessage(mid, t);
                });
              }
            }, (t: ITranslateTarget) => t.id);
          }
          .layoutWeight(1)
          .width('100%');
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.background_white'));
      }
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.KEYBOARD], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean, currentRatio: number) => {
      if (isVisible && currentRatio >= 1.0) {
        this.consumePendingAtPicks();
      }
    });
  }

  private bubbleBgColor(msg: Message): Resource {
    return msg.selfSend ? $r('app.color.tab_selected') : $r('app.color.background_white');
  }

  private bubbleTextColor(msg: Message): Resource {
    return msg.selfSend ? $r('app.color.badge_text') : $r('app.color.text_primary');
  }

  
  private textExpandControlColor(msg: Message): Resource {
    return msg.selfSend ? $r('app.color.badge_text') : $r('app.color.tab_selected');
  }

  
  private mergeForwardLabelColor(msg: Message): Resource {
    return msg.selfSend ? this.bubbleTextColor(msg) : $r('app.color.text_secondary');
  }

  private translateTargets(): ITranslateTarget[] {
    return [
      { id: 'en', title: $r('app.string.translate_lang_english') },
      { id: 'zh', title: $r('app.string.translate_lang_chinese') },
      { id: 'ja', title: $r('app.string.translate_lang_japanese') },
      { id: 'ko', title: $r('app.string.translate_lang_korean') }
    ];
  }

  private translatedLangNameForMessageId(messageId: number): string {
    return this.translatedLangNameMap.get(messageId) ?? '';
  }

  private translatedTextForMessageId(messageId: number): string {
    return this.translatedTextMap.get(messageId) ?? '';
  }

  private async runTranslateForMessage(messageId: number, target: ITranslateTarget): Promise<void> {
    const msg = this.messages.find((m: Message) => m.id === messageId) ?? null;
    if (msg == null || msg.type !== MessageType.TEXT) {
      return;
    }
    const originalText = (msg.content ?? '').trim();
    if (originalText.length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.msg_translate_failed') });
      } catch {
      }
      return;
    }

    const translating = this.resManager != null
      ? this.resManager.getStringSync($r('app.string.msg_translate_translating').id)
      : '...';
    this.translatedTextMap.set(messageId, translating);
    this.translatedLangNameMap.delete(messageId);
    this.translatedTextMap = new Map(this.translatedTextMap);
    this.translatedLangNameMap = new Map(this.translatedLangNameMap);

    
    const translated = originalText;
    this.translatedTextMap.set(messageId, translated);
    const langName = this.resManager != null ? this.resManager.getStringSync(target.title.id) : '';
    this.translatedLangNameMap.set(messageId, langName);
    this.translatedTextMap = new Map(this.translatedTextMap);
    this.translatedLangNameMap = new Map(this.translatedLangNameMap);
  }

  private resolvedIncomingDisplayName(msg: Message): string {
    const isGroup = this.chat.type === ChatType.GROUP;
    if (isGroup) {
      const mem = this.groupMemberMap.get(msg.sendId) ?? null;
      const nm = mem != null ? ((mem.remarkNickName ?? mem.nickName ?? '').trim()) : '';
      if (nm.length > 0) return nm;
    } else {
      const cn = ((this.chat.showName ?? '').trim());
      if (cn.length > 0) return cn;
    }
    const sn = (msg.senderName != null ? msg.senderName : '').trim();
    if (sn.length > 0) return sn;
    return String(msg.sendId);
  }

  private resolvedIncomingAvatarUrl(msg: Message): string | null {
    const isGroup = this.chat.type === ChatType.GROUP;
    if (isGroup) {
      const mem = this.groupMemberMap.get(msg.sendId) ?? null;
      if (mem != null) {
        const head = (mem.headImage ?? '').trim();
        if (head.length > 0) return head;
      }
      const sa = (msg.senderAvatar ?? '').trim();
      if (sa.length > 0) return sa;
      return this.chat.headImage ?? null;
    }
    const chatHead = (this.chat.headImage ?? '').trim();
    if (chatHead.length > 0) return chatHead;
    const sa = (msg.senderAvatar ?? '').trim();
    if (sa.length > 0) return sa;
    return null;
  }

  private resolvedGroupSenderNameLine(msg: Message): string {
    const mem = this.groupMemberMap.get(msg.sendId) ?? null;
    const nm = mem != null ? ((mem.remarkNickName ?? mem.nickName ?? '').trim()) : '';
    if (nm.length > 0) return nm;
    const sn = (msg.senderName != null ? msg.senderName : '').trim();
    if (sn.length > 0) return sn;
    return String(msg.sendId);
  }

  
  @Builder
  QuotedMessageBubble(msg: Message, q: QuoteMessageRef) {
    Column() {
      if (q.status === MessageStatus.RECALL) {
        Text($r('app.string.msg_quote_recalled'))
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'));
      } else {
        if ((q.sendNickName ?? '').trim().length > 0) {
          Text(`${(q.sendNickName ?? '').trim()}:`)
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 2 });
        }
        if (q.type === MessageType.IMAGE && parseImageUrl(q.content ?? '').length > 0) {
          Image(parseImageUrl(q.content ?? ''))
            .width(48)
            .height(48)
            .objectFit(ImageFit.Cover)
            .borderRadius(4)
            .margin({ top: 2 });
        } else if (q.type === MessageType.VIDEO && parseVideoCoverUrl(q.content ?? '').length > 0) {
          Image(parseVideoCoverUrl(q.content ?? ''))
            .width(48)
            .height(48)
            .objectFit(ImageFit.Cover)
            .borderRadius(4)
            .margin({ top: 2 });
        } else {
          Text(this.quoteBodyPreviewLine(q))
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
      }
    }
    .alignItems(HorizontalAlign.Start)
    .constraintSize({ maxWidth: 260 })
    .padding({ left: 6, right: 6, top: 4, bottom: 4 })
    .backgroundColor($r('app.color.chat_quote_background'))
    .borderRadius(BoxImDimens.Radius.md)
    .onClick(() => {
      if (this.isMultiSelectMode) {
        if (this.selectableInMultiSelectMode(msg)) {
          this.toggleMessageSelectionKey(this.messageKey(msg));
        }
        return;
      }
      this.scrollToMessageId(q.id);
    });
  }

  
  @Builder
  MergeForwardBubbleBlock(msg: Message) {
    Column({ space: 4 }) {
      Text(this.mergeForwardTitleForBubble(msg))
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.mergeForwardLabelColor(msg))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis });

      Column({ space: 3 }) {
        ForEach(this.mergeForwardPreviewItemsForBubble(msg), (it: IMergeForwardItem) => {
          Row() {
            Text((it.sendNickName ?? '').trim().length > 0 ? `${(it.sendNickName ?? '').trim()}:` : '')
              .fontSize(11)
              .fontColor(this.mergeForwardLabelColor(msg))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
            Text(it.type === MessageType.TEXT ?
              getContentPreview(MessageType.TEXT, it.content ?? '') :
              getContentPreview(it.type, it.content ?? ''))
              .fontSize(11)
              .fontColor(this.bubbleTextColor(msg))
              .maxLines(it.type === MessageType.TEXT ? 1 : 2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .constraintSize({ maxWidth: 180 })
              .margin({ left: 4 });
          }
          .alignItems(VerticalAlign.Top);
        }, (it: IMergeForwardItem) => `${msg.id}_${it.sendTime}_${it.id}_${it.type}_${it.sendId}`);
      }

      Text(this.mergeForwardCountSubtitleForBubble(msg))
        .fontSize(11)
        .fontColor(this.mergeForwardLabelColor(msg))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 2 });
    }
    .alignItems(HorizontalAlign.Start);
  }

  @Builder
  MessageRow(msg: Message) {
    Row() {
      
      if (this.isMultiSelectMode) {
        Column() {
          if (this.selectableInMultiSelectMode(msg)) {
            Column() {
              Row()
                .width(1)
                .height(this.multiSelectCircleTopPadVp());
              Row() {
                Text(this.isMessageSelectedKey(this.messageKey(msg)) ? '✓' : '')
                  .fontSize(11)
                  .fontColor($r('app.color.badge_text'));
              }
              .width(BoxImDimens.Icon.md)
              .height(BoxImDimens.Icon.md)
              .justifyContent(FlexAlign.Center)
              .alignItems(VerticalAlign.Center)
              .backgroundColor(this.isMessageSelectedKey(this.messageKey(msg)) ? $r('app.color.tab_selected') :
              Color.Transparent)
              .border({
                width: this.isMessageSelectedKey(this.messageKey(msg)) ? 0 : 1,
                color: $r('app.color.text_tertiary'),
                radius: BoxImDimens.Icon.md / 2
              });
            }
            .width(BoxImDimens.Button.heightLg)
            .height(BoxImDimens.Button.heightMd)
            .justifyContent(FlexAlign.Start)
            .alignItems(HorizontalAlign.Center)
            .onClick(() => {
              this.toggleMessageSelectionKey(this.messageKey(msg));
            });
          } else {
            Row()
              .width(BoxImDimens.Button.heightLg)
              .height(BoxImDimens.Button.heightMd);
          }
        }
        .width(BoxImDimens.Button.heightLg + BoxImDimens.Spacing.xs)
        .padding({ right: BoxImDimens.Spacing.xs })
        .justifyContent(FlexAlign.Start)
        .alignItems(HorizontalAlign.Start);
      }

      
      Row() {
        if (!msg.selfSend) {
          AvatarImage({
            url: this.resolvedIncomingAvatarUrl(msg),
            name: this.resolvedIncomingDisplayName(msg),
            avatarSize: 36
          })
            .margin({ right: 8, top: 2 })
            .onClick(() => {
              if (this.isMultiSelectMode) {
                if (this.selectableInMultiSelectMode(msg)) {
                  this.toggleMessageSelectionKey(this.messageKey(msg));
                }
                return;
              }
              
              try {
                this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(msg.sendId) } });
              } catch {
              }
            })
            .gesture(
              
              LongPressGesture({ repeat: false, duration: 350 })
                .onAction(() => {
                  if (this.isMultiSelectMode) {
                    return;
                  }
                  if (this.chat.type === ChatType.GROUP) {
                    this.addAtUserId(msg.sendId);
                  }
                })
            );
        }

        Column() {
        if (msg.receipt === true && this.chat.type === ChatType.GROUP) {
          Text($r('app.string.msg_receipt_badge'))
            .fontSize(10)
            .fontColor($r('app.color.tab_selected'))
            .margin({ bottom: 2 });
        }

        if (this.chat.type === ChatType.GROUP && !msg.selfSend && msg.sendId > 0) {
          Text(this.resolvedGroupSenderNameLine(msg))
            .fontSize(11)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 2 })
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.USER_INFO, params: { userId: String(msg.sendId) } });
            });
        }

        
        if (this.effectiveQuoteMessage(msg) != null) {
          Row() {
            this.QuotedMessageBubble(msg, this.effectiveQuoteMessage(msg)!);
          }
          .width('100%')
          .justifyContent(msg.selfSend ? FlexAlign.End : FlexAlign.Start)
          .margin({ bottom: 4 });
        } else if (msg.quoteMessageId != null && msg.quoteMessageId > 0) {
          Row() {
            Text($r('app.string.msg_quote_placeholder'))
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .padding({ left: 6, right: 6, top: 4, bottom: 4 })
              .backgroundColor($r('app.color.chat_quote_background'))
              .borderRadius(BoxImDimens.Radius.md);
          }
          .width('100%')
          .justifyContent(msg.selfSend ? FlexAlign.End : FlexAlign.Start)
          .margin({ bottom: 4 });
        }

        
        Row() {
          if (msg.selfSend) {
            Blank().layoutWeight(1);
          }
          Column() {
          if (msg.type === MessageType.IMAGE && parseImageUrl(msg.content ?? '').length > 0) {
            Image(parseImageUrl(msg.content ?? ''))
              .width(160)
              .height(160)
              .objectFit(ImageFit.Cover)
              .borderRadius(10)
              .onClick(() => { this.openImagePreview(parseImageUrl(msg.content ?? '')); })
              .parallelGesture(
                LongPressGesture({ repeat: false, duration: 500 })
                  .onAction(() => { void this.showMessageActions(msg); })
              );
          } else if (msg.type === MessageType.VIDEO) {
            
            if (parseVideoCoverUrl(msg.content ?? '').length > 0) {
              Stack({ alignContent: Alignment.Center }) {
                Image(parseVideoCoverUrl(msg.content ?? ''))
                  .width(200)
                  .height(140)
                  .objectFit(ImageFit.Cover);
                Column()
                  .width(200)
                  .height(140)
                  .backgroundColor($r('app.color.overlay_scrim'));
                SymbolGlyph($r('sys.symbol.play_fill'))
                  .fontSize(48)
                  .fontColor([Color.White]);
              }
              .width(200)
              .height(140)
              .borderRadius(10)
              .clip(true)
              .onClick(() => { void this.onRichMediaBubbleClick(msg); })
              .parallelGesture(
                LongPressGesture({ repeat: false, duration: 500 })
                  .onAction(() => { void this.showMessageActions(msg); })
              );
            } else if (parseVideoUrl(msg.content ?? '').length > 0) {
              Stack({ alignContent: Alignment.Center }) {
                Column()
                  .width(200)
                  .height(140)
                  .backgroundColor($r('app.color.chat_quote_background'))
                  .borderRadius(10);
                SymbolGlyph($r('sys.symbol.play_fill'))
                  .fontSize(44)
                  .fontColor([$r('app.color.text_primary')]);
              }
              .width(200)
              .height(140)
              .onClick(() => { void this.onRichMediaBubbleClick(msg); })
              .parallelGesture(
                LongPressGesture({ repeat: false, duration: 500 })
                  .onAction(() => { void this.showMessageActions(msg); })
              );
            }
          } else if (msg.type === MessageType.STICKER && parseStickerUrl(msg.content ?? '').length > 0) {
            Image(parseStickerUrl(msg.content ?? ''))
              .width(120)
              .height(120)
              .objectFit(ImageFit.Contain)
              .borderRadius(10);
          } else if (msg.type === MessageType.MERGE_FORWARD) {
            Column() {
              this.MergeForwardBubbleBlock(msg);
            }
            .constraintSize({ maxWidth: 234 })
            .alignItems(HorizontalAlign.Start)
            .onClick(() => {
              if (this.isMultiSelectMode) {
                if (this.selectableInMultiSelectMode(msg)) {
                  this.toggleMessageSelectionKey(this.messageKey(msg));
                }
                return;
              }
              this.openMergeForwardDetail(msg);
            });
          } else if (msg.type === MessageType.AUDIO) {
            Row({ space: 8 }) {
              SymbolGlyph(this.playingMsgId === msg.id ? $r('sys.symbol.pause') : $r('sys.symbol.play'))
                .fontSize(14)
                .fontColor([this.playingMsgId === msg.id ? $r('app.color.tab_selected') : this.bubbleTextColor(msg)]);
              Text(`${parseAudioDurationSec(msg.content ?? '') > 0 ? parseAudioDurationSec(msg.content ?? '') : 0}"`)
                .fontSize(14)
                .fontColor(this.playingMsgId === msg.id ? $r('app.color.tab_selected') : this.bubbleTextColor(msg));
            }
            .alignItems(VerticalAlign.Center)
            .constraintSize({
              minWidth: Math.min(220, Math.max(72, 72 + Math.round(parseAudioDurationSec(msg.content ?? '')) * 5))
            })
            .onClick(() => {
              if (this.isMultiSelectMode) {
                if (this.selectableInMultiSelectMode(msg)) {
                  this.toggleMessageSelectionKey(this.messageKey(msg));
                }
                return;
              }
              void this.onRichMediaBubbleClick(msg);
            })
            .parallelGesture(
              LongPressGesture({ repeat: false, duration: 500 })
                .onAction(() => { void this.showMessageActions(msg); })
            );
          } else if (msg.type === MessageType.ACT_RT_VOICE || msg.type === MessageType.ACT_RT_VIDEO) {
            Row({ space: 8 }) {
              SymbolGlyph(msg.type === MessageType.ACT_RT_VIDEO ? $r('sys.symbol.video') : $r('sys.symbol.phone'))
                .fontSize(18)
                .fontColor([this.bubbleTextColor(msg)]);
              Text(this.getMessageDisplayText(msg))
                .fontSize(15)
                .fontColor(this.bubbleTextColor(msg))
                .constraintSize({ minWidth: 0, maxWidth: '100%' })
                .maxLines(6)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
            }
            .alignItems(VerticalAlign.Center)
            .constraintSize({ minWidth: 0, maxWidth: '100%' });
          } else if (msg.type === MessageType.USER_CARD) {
            Column() {
              Row({ space: 8 }) {
                AvatarImage({
                  url: parseUserCardContent(msg.content ?? '').headImage ?? null,
                  name: parseUserCardContent(msg.content ?? '').nickName ?? '',
                  avatarSize: 36
                })
                  .margin({ right: 4 });
                Text((parseUserCardContent(msg.content ?? '').nickName ?? '').length > 0
                  ? parseUserCardContent(msg.content ?? '').nickName!
                  : String(parseUserCardContent(msg.content ?? '').userId ?? ''))
                  .fontSize(15)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1);
              }
              .width('100%')
              .padding({ left: 8, right: 8, top: 6, bottom: 6 });
              Row() {
                Text($r('app.string.content_desc_user_card'))
                  .fontSize(11)
                  .fontColor($r('app.color.text_secondary'));
              }
              .width('100%')
              .padding({ left: 8, right: 8, bottom: 6 });
            }
            .width(180)
            .backgroundColor($r('app.color.background_white'))
            .borderRadius(10);
          } else if (msg.type === MessageType.GROUP_CARD) {
            Column() {
              Row({ space: 8 }) {
                AvatarImage({
                  url: parseGroupCardContent(msg.content ?? '').headImage ?? null,
                  name: parseGroupCardContent(msg.content ?? '').groupName ?? '',
                  avatarSize: 36
                })
                  .margin({ right: 4 });
                Text((parseGroupCardContent(msg.content ?? '').groupName ?? '').length > 0
                  ? parseGroupCardContent(msg.content ?? '').groupName!
                  : String(parseGroupCardContent(msg.content ?? '').groupId ?? ''))
                  .fontSize(15)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1);
              }
              .width('100%')
              .padding({ left: 8, right: 8, top: 6, bottom: 6 });
              Row() {
                Text($r('app.string.content_desc_group_card'))
                  .fontSize(11)
                  .fontColor($r('app.color.text_secondary'));
              }
              .width('100%')
              .padding({ left: 8, right: 8, bottom: 6 });
            }
            .width(180)
            .backgroundColor($r('app.color.background_white'))
            .borderRadius(10);
          } else if (msg.type === MessageType.FILE) {
            Column() {
              Text(parseFilePayload(msg.content ?? '').name)
                .fontSize(14)
                .fontColor(this.bubbleTextColor(msg))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
              Row({ space: 6 }) {
                if ((parseFilePayload(msg.content ?? '').size ?? 0) > 0) {
                  Text(formatFileSize(parseFilePayload(msg.content ?? '').size!))
                    .fontSize(11)
                    .fontColor($r('app.color.text_tertiary'));
                }
                Text($r('app.string.pick_file'))
                  .fontSize(11)
                  .fontColor($r('app.color.text_tertiary'));
              }
              .margin({ top: 4 });
            }
          } else if (msg.status === MessageStatus.RECALL) {
            
            Column({ space: 6 }) {
              Text($r('app.string.msg_recall'))
                .fontSize(12)
                .fontColor($r('app.color.text_tertiary'));

              if (msg.selfSend && msg.id > 0 && this.recallReeditMap.has(msg.id)) {
                Button($r('app.string.msg_action_reedit'))
                  .fontSize(12)
                  .height(28)
                  .backgroundColor(Color.Transparent)
                  .fontColor($r('app.color.tab_selected'))
                  .onClick(() => {
                    const t = (this.recallReeditMap.get(msg.id) ?? '').trim();
                    if (t.length > 0) {
                      this.inputText = t;
                      void saveChatDraft(this.chat.id, this.inputText);
                    }
                  });
              }
            }
          } else if (msg.type === MessageType.TEXT) {
            
            Column({ space: 2 }) {
              if (this.textNeedsExpandToggle(this.getMessageDisplayText(msg))) {
                Row() {
                  Text(this.getMessageDisplayText(msg))
                    .width('100%')
                    .lineHeight(CHAT_TEXT_LINE_HEIGHT_VP)
                    .constraintSize({
                      minWidth: 0,
                      maxHeight: this.collapsedRichTextMaxHeightVp(msg, false) >= 0 ?
                        this.collapsedRichTextMaxHeightVp(msg, false) : 10000
                    })
                    .fontSize(15)
                    .maxLines(this.textCollapsedMaxLinesForTextMsg(msg))
                    .textOverflow({ overflow: this.textCollapsedOverflowForTextMsg(msg) })
                    .textAlign(msg.selfSend ? TextAlign.End : TextAlign.Start)
                    .fontColor(msg.status === MessageStatus.FAILED ? $r('app.color.error') : this.bubbleTextColor(msg));
                }
                .width('100%')
                .constraintSize({ minWidth: 0 });
              } else {
                Text(this.getMessageDisplayText(msg))
                  .constraintSize({ minWidth: 0, maxWidth: '100%' })
                  .lineHeight(CHAT_TEXT_LINE_HEIGHT_VP)
                  .fontSize(15)
                  .maxLines(this.textCollapsedMaxLinesForTextMsg(msg))
                  .textOverflow({ overflow: this.textCollapsedOverflowForTextMsg(msg) })
                  .textAlign(msg.selfSend ? TextAlign.End : TextAlign.Start)
                  .fontColor(msg.status === MessageStatus.FAILED ? $r('app.color.error') : this.bubbleTextColor(msg));
              }

              if (this.textShowExpandControlForTextMsg(msg)) {
                Button(this.isTextMessageExpanded(this.messageKey(msg)) ? $r('app.string.chat_text_collapse') :
                  $r('app.string.chat_text_expand'))
                  .type(ButtonType.Normal)
                  .fontSize(12)
                  .fontColor(this.textExpandControlColor(msg))
                  .backgroundColor(Color.Transparent)
                  .padding({ left: 0, right: 0, top: 2, bottom: 0 })
                  .height(28)
                  .alignSelf(msg.selfSend ? ItemAlign.End : ItemAlign.Start)
                  .onClick(() => {
                    this.toggleTextMessageExpanded(this.messageKey(msg));
                  });
              }

              if (msg.id > 0 && this.translatedTextMap.has(msg.id)) {
                if (this.translatedLangNameForMessageId(msg.id).length > 0) {
                  Text(this.translatedLangNameForMessageId(msg.id))
                    .fontSize(11)
                    .fontColor($r('app.color.text_tertiary'))
                    .alignSelf(msg.selfSend ? ItemAlign.End : ItemAlign.Start);
                }
                if (this.textNeedsExpandToggle(this.translatedTextForMessageId(msg.id))) {
                  Row() {
                    Text(this.translatedTextForMessageId(msg.id))
                      .width('100%')
                      .lineHeight(CHAT_TEXT_LINE_HEIGHT_VP - 2)
                      .constraintSize({
                        minWidth: 0,
                        maxHeight: this.collapsedRichTextMaxHeightVp(msg, true) >= 0 ?
                          this.collapsedRichTextMaxHeightVp(msg, true) : 10000
                      })
                      .fontSize(13)
                      .maxLines(this.textCollapsedMaxLinesForTranslation(msg))
                      .textOverflow({ overflow: this.textCollapsedOverflowForTranslation(msg) })
                      .textAlign(msg.selfSend ? TextAlign.End : TextAlign.Start)
                      .fontColor(this.bubbleTextColor(msg));
                  }
                  .width('100%')
                  .constraintSize({ minWidth: 0 });
                } else {
                  Text(this.translatedTextForMessageId(msg.id))
                    .constraintSize({ minWidth: 0, maxWidth: '100%' })
                    .lineHeight(CHAT_TEXT_LINE_HEIGHT_VP - 2)
                    .fontSize(13)
                    .maxLines(this.textCollapsedMaxLinesForTranslation(msg))
                    .textOverflow({ overflow: this.textCollapsedOverflowForTranslation(msg) })
                    .textAlign(msg.selfSend ? TextAlign.End : TextAlign.Start)
                    .fontColor(this.bubbleTextColor(msg));
                }
              }
            }
            .alignItems(msg.selfSend ? HorizontalAlign.End : HorizontalAlign.Start)
            .constraintSize({ minWidth: 0, maxWidth: '100%' });
          } else {
            Column({ space: 2 }) {
              if (this.textNeedsExpandToggle(this.getMessageDisplayText(msg))) {
                Row() {
                  Text(this.getMessageDisplayText(msg))
                    .width('100%')
                    .lineHeight(CHAT_TEXT_LINE_HEIGHT_VP)
                    .constraintSize({
                      minWidth: 0,
                      maxHeight: this.collapsedRichTextMaxHeightVp(msg, false) >= 0 ?
                        this.collapsedRichTextMaxHeightVp(msg, false) : 10000
                    })
                    .fontSize(15)
                    .maxLines(this.textCollapsedMaxLinesForTextMsg(msg))
                    .textOverflow({ overflow: this.textCollapsedOverflowForTextMsg(msg) })
                    .textAlign(msg.selfSend ? TextAlign.End : TextAlign.Start)
                    .fontColor(msg.status === MessageStatus.FAILED ? $r('app.color.error') : this.bubbleTextColor(msg));
                }
                .width('100%')
                .constraintSize({ minWidth: 0 });
              } else {
                Text(this.getMessageDisplayText(msg))
                  .constraintSize({ minWidth: 0, maxWidth: '100%' })
                  .lineHeight(CHAT_TEXT_LINE_HEIGHT_VP)
                  .fontSize(15)
                  .maxLines(this.textCollapsedMaxLinesForTextMsg(msg))
                  .textOverflow({ overflow: this.textCollapsedOverflowForTextMsg(msg) })
                  .textAlign(msg.selfSend ? TextAlign.End : TextAlign.Start)
                  .fontColor(msg.status === MessageStatus.FAILED ? $r('app.color.error') : this.bubbleTextColor(msg));
              }
              if (this.textShowExpandControlForTextMsg(msg)) {
                Button(this.isTextMessageExpanded(this.messageKey(msg)) ? $r('app.string.chat_text_collapse') :
                  $r('app.string.chat_text_expand'))
                  .type(ButtonType.Normal)
                  .fontSize(12)
                  .fontColor(this.textExpandControlColor(msg))
                  .backgroundColor(Color.Transparent)
                  .padding({ left: 0, right: 0, top: 2, bottom: 0 })
                  .height(28)
                  .alignSelf(msg.selfSend ? ItemAlign.End : ItemAlign.Start)
                  .onClick(() => {
                    this.toggleTextMessageExpanded(this.messageKey(msg));
                  });
              }
            }
            .alignItems(msg.selfSend ? HorizontalAlign.End : HorizontalAlign.Start)
            .constraintSize({ minWidth: 0, maxWidth: '100%' });
          }
          }
          .width(this.textBubblePreferMaxWidth(msg) ? '78%' : undefined)
          .padding({ left: 10, right: 10, top: 8, bottom: 8 })
          .backgroundColor(this.bubbleBgColor(msg))
          .borderRadius(12)
          .clip(true)
          .flexShrink(1)
          .alignItems(msg.selfSend ? HorizontalAlign.End : HorizontalAlign.Start)
          .constraintSize({ minWidth: 0, maxWidth: '78%' })
          .onClick(() => {
            if (this.isMultiSelectMode) {
              if (!this.selectableInMultiSelectMode(msg)) return;
              this.toggleMessageSelectionKey(this.messageKey(msg));
              return;
            }
            void this.onRichMediaBubbleClick(msg);
          })
          .bindPopup(this.showMessageMenu && this.menuMessageKey === this.messageKey(msg), {
            builder: (): void => {
              const cur = this.currentMenuMessage();
              if (cur != null) {
                this.MessageMenuPopup(cur);
              }
            },
            popupColor: Color.Transparent,
            enableArrow: true,
            mask: true
          });

          if (!msg.selfSend) {
            Blank().layoutWeight(1);
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Bottom)

        
        if (this.hasSelfMessageStatusRow(msg)) {
          Row({ space: 4 }) {
            if (msg.receipt === true && this.chat.type === ChatType.GROUP) {
              if (this.isGroupReceiptOk(msg)) {
                
                SymbolGlyph($r('sys.symbol.checkmark_circle_fill'))
                  .fontSize(14)
                  .fontColor([$r('app.color.button_success')]);
              } else {
                Text(this.receiptReadCountLine(msg))
                  .fontSize(10)
                  .fontColor($r('app.color.tab_selected'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .constraintSize({ maxWidth: 200 });
              }
            }
            if (this.shouldShowDeliveryStatusIcon(msg)) {
              this.StatusIcon(msg.status);
            }
          }
          .margin({ top: 1 })
          .padding({ left: 3, right: 3 })
          .alignItems(VerticalAlign.Center);
        }
        }
        .layoutWeight(1)
        .constraintSize({ minWidth: 0, maxWidth: '100%' })
        .alignItems(msg.selfSend ? HorizontalAlign.End : HorizontalAlign.Start);

        if (msg.selfSend) {
          AvatarImage({
            url: TokenManager.getHeadImageThumb().length > 0 ? TokenManager.getHeadImageThumb() : null,
            avatarSize: 36
          })
            .margin({ left: 8, top: 2 })
            .onClick(() => {
              if (this.isMultiSelectMode) {
                if (this.selectableInMultiSelectMode(msg)) {
                  this.toggleMessageSelectionKey(this.messageKey(msg));
                }
              }
            });
        }
      }
      .layoutWeight(1)
      .justifyContent(msg.selfSend ? FlexAlign.End : FlexAlign.Start);
    }
    .width('100%')
    .padding({
      left: BoxImDimens.Spacing.lg,
      right: BoxImDimens.Spacing.lg,
      top: 6,
      bottom: 6
    })
    .alignItems(VerticalAlign.Top)
    .backgroundColor(this.messageRowBackground(msg))
    .borderRadius(10)
    .clip(true)
    .gesture(
      LongPressGesture({ repeat: false, duration: 500 })
        .onAction(() => { void this.showMessageActions(msg); })
    );
  }
}
