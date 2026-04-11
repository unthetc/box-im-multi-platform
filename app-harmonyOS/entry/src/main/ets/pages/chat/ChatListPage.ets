
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import type { ChatMessageSearchResult } from '../../core/domain/repository/ChatRepository';
import { GlobalStateManager, type FriendOnlineStatusPayload } from '../../core/common/state/GlobalStateManager';
import type { Chat } from '../../core/domain/model/Chat';
import { ChatType } from '../../core/domain/model/Chat';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { Routes } from '../../core/navigation/Routes';
import { ensureChatDraftsLoaded, getChatDraftSync } from '../../core/common/store/ChatDraftStore';
import { formatChatListTime } from '../../core/common/util/ChatTimeUtils';
import { WebSocketManager } from '../../core/network/websocket/WebSocketManager';
import { AppStateManager } from '../../core/common/state/AppStateManager';
import { TokenManager } from '../../core/common/manager/TokenManager';
import { log } from '../../core/common/util/Logger';
import { formatKeyedTipMessage, stripNameUidPlaceholders } from '../../core/common/util/KeyedTipFormatter';
import type { IResourceManager } from '../../core/common/util/KeyedTipFormatter';
import { transformEmojiCodes } from '../../core/common/util/EmojiUtils';
import { friendRepository } from '../../feature/friend/data/repository/FriendRepositoryImpl';
import { groupRepository } from '../../feature/group/data/repository/GroupRepositoryImpl';
import type { Friend } from '../../core/domain/model/Friend';
import type { Group } from '../../core/domain/model/Group';

interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Component
export struct ChatListPage {
  @Prop showToolbar: boolean = true;
  
  @Prop @Watch('onShowSearchPanelFromParent') showSearchPanel: boolean = false;
  @Prop @Watch('onSearchQueryFromParent') searchQuery: string = '';
  
  @Prop @Watch('onChatListPatchSignal') chatListPatchSignal: number = 0;
  @State chats: Chat[] = [];
  @State loading: boolean = true;
  @State messageSearchResults: ChatMessageSearchResult[] = [];
  @State isSearching: boolean = false;
  @State showConnBanner: boolean = false;
  @State connBannerText: string = '';
  
  @State listSwipeEpoch: number = 0;
  onChatClick: (c: Chat) => void = () => {};
  onSearchQueryChange: (v: string) => void = () => {};
  
  onNavigateToMessage: (chatId: string, messageId: number) => void = () => {};
  private resManager: IResourceManager | null = null;
  private refreshTimerId: number = -1;
  private hasLoaded: boolean = false;
  private refreshCb: () => void = () => {
    
    if (this.refreshTimerId >= 0) {
      return;
    }
    this.refreshTimerId = setTimeout(() => {
      this.refreshTimerId = -1;
      this.loadChats();
    }, 0) as number;
  };
  private connPollTimerId: number = -1;
  private searchDebounceTimerId: number = -1;
  
  private readonly onChatUpdatedCb: (chatId: string) => void = (chatId: string): void => {
    log('ChatList', `onChatUpdated chatId=${chatId}`);
    void this.patchSingleChatRow(chatId);
  };
  private readonly onFriendOnlineCb: (p: FriendOnlineStatusPayload) => void = (p: FriendOnlineStatusPayload): void => {
    if (p.userId <= 0) return;
    let changed = false;
    const next: Chat[] = [];
    for (let i = 0; i < this.chats.length; i++) {
      const c = this.chats[i];
      if (c.type === ChatType.PRIVATE && c.targetId === p.userId && c.isOnline !== p.online) {
        const patched = this.snapshotChatRow(c);
        patched.isOnline = p.online;
        next.push(patched);
        changed = true;
      } else {
        next.push(c);
      }
    }
    if (changed) {
      this.chats = next;
    }
  };

  
  private snapshotChatRow(c: Chat): Chat {
    return {
      id: c.id,
      type: c.type,
      targetId: c.targetId,
      showName: c.showName,
      headImage: c.headImage,
      lastContent: c.lastContent,
      lastSendTime: c.lastSendTime,
      unreadCount: c.unreadCount,
      isDnd: c.isDnd,
      isTop: c.isTop,
      atMe: c.atMe,
      atAll: c.atAll,
      isOnline: c.isOnline,
      sendNickName: c.sendNickName ?? null,
      companyName: c.companyName ?? null
    };
  }

  private async enrichChatDisplayFields(list: Chat[]): Promise<Chat[]> {
    
    const friends: Friend[] = await friendRepository.getFriendList();
    const groups: Group[] = await groupRepository.getGroupList();
    const friendMap: Map<number, Friend> = new Map();
    for (let i = 0; i < friends.length; i++) friendMap.set(friends[i].id, friends[i]);
    const groupMap: Map<number, Group> = new Map();
    for (let j = 0; j < groups.length; j++) groupMap.set(groups[j].id, groups[j]);

    const out: Chat[] = [];
    for (let k = 0; k < list.length; k++) {
      const c = list[k];
      if (c.type === ChatType.PRIVATE) {
        const f = friendMap.get(c.targetId);
        if (f) {
          const nm = (f.remarkNickName != null && f.remarkNickName.trim().length > 0) ? f.remarkNickName : f.nickName;
          const next: Chat = {
            id: c.id,
            type: c.type,
            targetId: c.targetId,
            showName: (nm != null && nm.length > 0) ? nm : c.showName,
            headImage: f.headImage != null ? f.headImage : c.headImage,
            lastContent: c.lastContent,
            lastSendTime: c.lastSendTime,
            unreadCount: c.unreadCount,
            isDnd: c.isDnd,
            isTop: c.isTop,
            atMe: c.atMe,
            atAll: c.atAll,
            isOnline: f.online,
            sendNickName: c.sendNickName ?? null,
            companyName: f.companyName != null ? f.companyName : (c.companyName ?? null)
          };
          out.push(next);
          continue;
        }
      } else if (c.type === ChatType.GROUP) {
        const g = groupMap.get(c.targetId);
        if (g) {
          const nm = (g.remarkGroupName != null && g.remarkGroupName.trim().length > 0) ? g.remarkGroupName : g.name;
          const head = (g.headImageThumb != null && g.headImageThumb.length > 0)
            ? g.headImageThumb
            : (g.headImage ?? null);
          const next: Chat = {
            id: c.id,
            type: c.type,
            targetId: c.targetId,
            showName: (nm != null && nm.length > 0) ? nm : c.showName,
            headImage: head != null ? head : c.headImage,
            lastContent: c.lastContent,
            lastSendTime: c.lastSendTime,
            unreadCount: c.unreadCount,
            isDnd: c.isDnd,
            isTop: c.isTop,
            atMe: c.atMe,
            atAll: c.atAll,
            isOnline: c.isOnline,
            sendNickName: c.sendNickName ?? null,
            companyName: c.companyName ?? null
          };
          out.push(next);
          continue;
        }
      }
      out.push(this.snapshotChatRow(c));
    }
    return out;
  }

  private async patchSingleChatRow(chatId: string): Promise<void> {
    const id = (chatId ?? '').trim();
    if (id.length === 0) return;
    const base = await chatRepository.getChat(id);
    if (!base) {
      const next = this.chats.filter((c: Chat) => c.id !== id);
      if (next.length !== this.chats.length) {
        this.chats = next;
      }
      return;
    }
    let row: Chat = this.snapshotChatRow(base);
    try {
      const enriched = await this.enrichChatDisplayFields([base]);
      if (enriched.length > 0) {
        row = enriched[0];
      }
    } catch {
    }
    const next: Chat[] = [];
    let replaced = false;
    for (let i = 0; i < this.chats.length; i++) {
      const c = this.chats[i];
      if (c.id === id) {
        next.push(row);
        replaced = true;
      } else {
        next.push(c);
      }
    }
    if (!replaced) {
      next.push(row);
    }
    next.sort((a: Chat, b: Chat) => {
      if (a.isTop !== b.isTop) return a.isTop ? -1 : 1;
      return b.lastSendTime - a.lastSendTime;
    });
    this.chats = next;
  }

  private onChatListPatchSignal(): void {
    this.applyPendingChatPatchesFromGlobal();
  }

  
  private applyPendingChatPatchesFromGlobal(): void {
    const ids = GlobalStateManager.takePendingChatUpdatedIds();
    for (let i = 0; i < ids.length; i++) {
      void this.patchSingleChatRow(ids[i]);
    }
  }

  async loadChats(): Promise<void> {
    if (!this.hasLoaded) {
      this.loading = true;
    }
    await ensureChatDraftsLoaded();
    const base = await chatRepository.getChats();
    try {
      const enriched = await this.enrichChatDisplayFields(base);
      
      this.chats = enriched.slice();
    } catch {
      const next: Chat[] = [];
      for (let j = 0; j < base.length; j++) {
        next.push(this.snapshotChatRow(base[j]));
      }
      this.chats = next;
    }
    this.loading = false;
    this.hasLoaded = true;
  }

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  private onSearchQueryFromParent(): void {
    this.scheduleMessageSearch();
  }

  private onShowSearchPanelFromParent(): void {
    if (!this.showSearchPanel && this.searchDebounceTimerId >= 0) {
      clearTimeout(this.searchDebounceTimerId);
      this.searchDebounceTimerId = -1;
    }
    this.scheduleMessageSearch();
  }

  private startConnBannerPoll(): void {
    this.stopConnBannerPoll();
    const tick = (): void => {
      if (!TokenManager.isLoggedIn()) {
        this.showConnBanner = false;
        return;
      }
      const connecting = WebSocketManager.isSocketConnecting();
      const wsOk = WebSocketManager.isConnected();
      const init = AppStateManager.isInitialized();
      if (connecting) {
        this.connBannerText = this.getStr($r('app.string.message_connecting_socket'));
        this.showConnBanner = true;
      } else if (wsOk && !init) {
        this.connBannerText = this.getStr($r('app.string.message_syncing'));
        this.showConnBanner = true;
      } else if (!wsOk) {
        this.connBannerText = this.getStr($r('app.string.message_reconnecting'));
        this.showConnBanner = true;
      } else {
        this.showConnBanner = false;
      }
    };
    tick();
    const tid = setInterval(tick, 800);
    this.connPollTimerId = typeof tid === 'number' ? tid : -1;
  }

  private stopConnBannerPoll(): void {
    if (this.connPollTimerId >= 0) {
      clearInterval(this.connPollTimerId);
      this.connPollTimerId = -1;
    }
  }

  private scheduleMessageSearch(): void {
    if (this.searchDebounceTimerId >= 0) {
      clearTimeout(this.searchDebounceTimerId);
      this.searchDebounceTimerId = -1;
    }
    if (!this.showSearchPanel) {
      this.messageSearchResults = [];
      this.isSearching = false;
      return;
    }
    const q = this.searchQuery.trim();
    if (q.length === 0) {
      this.messageSearchResults = [];
      this.isSearching = false;
      return;
    }
    const tid = setTimeout((): void => {
      this.searchDebounceTimerId = -1;
      void this.runMessageSearch(q);
    }, 280);
    this.searchDebounceTimerId = typeof tid === 'number' ? tid : -1;
  }

  private async runMessageSearch(q: string): Promise<void> {
    this.isSearching = true;
    this.messageSearchResults = await chatRepository.searchMessagesLocal(q, 80);
    this.isSearching = false;
  }

  private getDisplayChats(): Chat[] {
    if (!this.showSearchPanel) {
      return this.chats;
    }
    const q = this.searchQuery.trim().toLowerCase();
    if (q.length === 0) {
      return this.chats;
    }
    
    return this.chats.filter((c: Chat) => c.showName.toLowerCase().includes(q));
  }

  private chatSubtitle(c: Chat): string {
    const draft = getChatDraftSync(c.id);
    if (draft.length > 0) {
      return (this.resManager != null ?
        this.resManager.getStringSync($r('app.string.chat_draft_prefix').id) : '') + draft;
    }
    if (c.lastContent != null && c.lastContent.length > 0) {
      let text = c.lastContent;
      
      text = transformEmojiCodes(text);
      
      if (text.trim().startsWith('{')) {
        const uid = TokenManager.getUserId();
        text = formatKeyedTipMessage(text, this.resManager, uid);
      }
      return stripNameUidPlaceholders(text);
    }
    return this.getStr($r('app.string.no_message'));
  }

  private formatSenderPrefix(name: string): string {
    const tpl = this.getStr($r('app.string.chat_sender_prefix'));
    return tpl.replace('%s', name);
  }

  
  private closeSwipeMenus(): void {
    this.listSwipeEpoch++;
  }

  private chatRowForSearch(chatId: string): Chat | null {
    for (let i = 0; i < this.chats.length; i++) {
      if (this.chats[i].id === chatId) {
        return this.chats[i];
      }
    }
    return null;
  }

  private messageSearchRowDisplay(r: ChatMessageSearchResult): ChatMessageSearchResult {
    const c = this.chatRowForSearch(r.chatId);
    if (c == null) {
      return r;
    }
    return {
      chatId: r.chatId,
      showName: c.showName,
      headImage: c.headImage,
      matchCount: r.matchCount,
      messageId: r.messageId,
      sendTime: r.sendTime,
      previewText: r.previewText
    };
  }

  
  private async applyPin(c: Chat): Promise<void> {
    this.closeSwipeMenus();
    log('ChatList', `applyPin chatId=${c.id} from=${c.isTop} to=${!c.isTop}`);
    await chatRepository.setChatTop(c.id, !c.isTop);
  }

  private async applyMute(c: Chat): Promise<void> {
    this.closeSwipeMenus();
    log('ChatList', `applyMute chatId=${c.id} from=${c.isDnd} to=${!c.isDnd}`);
    await chatRepository.setChatDnd(c.id, !c.isDnd);
  }

  
  private async applyDelete(c: Chat): Promise<void> {
    this.closeSwipeMenus();
    await chatRepository.deleteChat(c.id);
  }

  @Builder
  ConnectionBanner() {
    if (this.showConnBanner) {
      Row() {
        Text(this.connBannerText)
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .textAlign(TextAlign.Center);
      }
      .width('100%')
      .padding({
        top: BoxImDimens.Spacing.sm,
        bottom: BoxImDimens.Spacing.sm,
        left: BoxImDimens.Spacing.md,
        right: BoxImDimens.Spacing.md
      })
      .backgroundColor($r('app.color.background_white'));
    }
  }

  @Builder
  SearchSectionTitle(title: Resource) {
    Text(title)
      .fontSize(12)
      .fontColor($r('app.color.text_tertiary'))
      .width('100%')
      .padding({
        left: BoxImDimens.Spacing.md,
        right: BoxImDimens.Spacing.md,
        top: BoxImDimens.Spacing.sm,
        bottom: 4
      });
  }

  @Builder
  SwipeEndRow(chat: Chat) {
    Row() {
      Button({ type: ButtonType.Normal }) {
        Text(chat.isTop ? $r('app.string.chat_swipe_untop') : $r('app.string.chat_swipe_top'))
          .fontSize(11)
          .fontColor($r('app.color.badge_text'))
          .fontWeight(FontWeight.Medium);
      }
      .width(56)
      .height('100%')
      .padding(0)
      .borderRadius(0)
      .backgroundColor($r('app.color.button_success'))
      .onClick(() => {
        void this.applyPin(chat);
      });
      Button({ type: ButtonType.Normal }) {
        Text(chat.isDnd ? $r('app.string.chat_swipe_notify') : $r('app.string.chat_swipe_dnd'))
          .fontSize(11)
          .fontColor($r('app.color.badge_text'))
          .fontWeight(FontWeight.Medium);
      }
      .width(56)
      .height('100%')
      .padding(0)
      .borderRadius(0)
      .backgroundColor($r('app.color.button_neutral'))
      .onClick(() => {
        void this.applyMute(chat);
      });
      Button({ type: ButtonType.Normal }) {
        Text($r('app.string.chat_swipe_delete'))
          .fontSize(11)
          .fontColor($r('app.color.badge_text'))
          .fontWeight(FontWeight.Medium);
      }
      .width(56)
      .height('100%')
      .padding(0)
      .borderRadius(0)
      .backgroundColor($r('app.color.button_danger'))
      .onClick(() => {
        void this.applyDelete(chat);
      });
    }
    .height('100%');
  }

  @Builder
  ChatRowContent(c: Chat) {
    Row() {
      AvatarImage({ url: c.headImage, name: c.showName, avatarSize: BoxImDimens.Avatar.sm })
        .margin({ right: BoxImDimens.Spacing.sm });
      Column() {
        Row() {
          Text(c.showName)
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1);
          if (c.isTop) {
            SymbolGlyph($r('sys.symbol.pin'))
              .fontSize(14)
              .fontColor([$r('app.color.tab_selected')])
              .margin({ left: 6, top: 1 });
          }
          if (c.companyName != null && c.companyName.length > 0) {
            Text(c.companyName)
              .fontSize(10)
              .fontColor($r('app.color.tab_selected'))
              .fontWeight(FontWeight.Medium)
              .margin({ left: 4 })
              .maxLines(1);
          }
        }
        .width('100%');
        Row() {
          if (c.atMe) {
            Text($r('app.string.message_at_me'))
              .fontSize(11)
              .fontColor($r('app.color.error'))
              .margin({ right: 4 });
          } else if (c.atAll) {
            Text($r('app.string.message_at_all'))
              .fontSize(11)
              .fontColor($r('app.color.error'))
              .margin({ right: 4 });
          }
          if (c.type === ChatType.GROUP && c.sendNickName != null && c.sendNickName.length > 0) {
            Text(this.formatSenderPrefix(c.sendNickName))
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .maxLines(1);
          }
          Text(this.chatSubtitle(c))
            .fontSize(12)
            .fontColor(getChatDraftSync(c.id).length > 0 ? $r('app.color.tab_selected') : $r('app.color.text_tertiary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1);
          if (c.isDnd) {
            SymbolGlyph($r('sys.symbol.bell_slash'))
              .fontSize(12)
              .fontColor([$r('app.color.text_tertiary')])
              .margin({ left: 6, top: 1 });
          }
        }
        .width('100%')
        .margin({ top: 4 });
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start);
      Column() {
        Text(formatChatListTime(c.lastSendTime))
          .fontSize(11)
          .fontColor($r('app.color.text_secondary'));
        if (c.unreadCount > 0) {
          if (c.isDnd) {
            
            Row() {
            }
            .width(10)
            .height(10)
            .backgroundColor($r('app.color.badge_background'))
            .borderRadius(5)
            .margin({ top: 6 });
          } else {
            Text(c.unreadCount > 99 ? this.getStr($r('app.string.badge_overflow')) : String(c.unreadCount))
              .fontSize(10)
              .fontColor($r('app.color.badge_text'))
              .backgroundColor($r('app.color.badge_background'))
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(10)
              .margin({ top: 4 });
          }
        }
      }
      .alignItems(HorizontalAlign.End)
      .margin({ left: BoxImDimens.Spacing.xs });
    }
    .width('100%')
    .height(64)
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(c.isTop ? $r('app.color.chat_screen_background') : $r('app.color.background_white'));
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) {
        this.resManager = ctxObj.resourceManager;
      }
    }
    GlobalStateManager.addRefreshChatsListener(this.refreshCb);
    GlobalStateManager.addChatUpdatedListener(this.onChatUpdatedCb);
    GlobalStateManager.addFriendOnlineStatusListener(this.onFriendOnlineCb);
    void this.loadChats().then(() => {
      this.applyPendingChatPatchesFromGlobal();
    });
    this.startConnBannerPoll();
  }

  aboutToDisappear(): void {
    GlobalStateManager.removeRefreshChatsListener(this.refreshCb);
    GlobalStateManager.removeChatUpdatedListener(this.onChatUpdatedCb);
    GlobalStateManager.removeFriendOnlineStatusListener(this.onFriendOnlineCb);
    this.stopConnBannerPoll();
    if (this.searchDebounceTimerId >= 0) {
      clearTimeout(this.searchDebounceTimerId);
      this.searchDebounceTimerId = -1;
    }
  }

  build() {
    Column() {
      if (this.showToolbar) {
        Row() {
          Text($r('app.string.chat_list_title'))
            .fontSize(18)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1);
          Button($r('app.string.system_message'))
            .fontSize(14)
            .fontColor($r('app.color.tab_selected'))
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: Routes.CHAT_SYSTEM });
            });
        }
        .width('100%')
        .padding({ left: 12, right: 8, top: 8, bottom: 4 });
      }

      this.ConnectionBanner();

      if (this.showSearchPanel) {
        TextInput({ placeholder: $r('app.string.chat_search_hint'), text: this.searchQuery })
          .width('100%')
          .height(40)
          .margin({ left: 12, right: 12, bottom: 8 })
          .onChange((v: string) => {
            this.onSearchQueryChange(v);
          });
      }

      if (this.loading) {
        Text($r('app.string.loading'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(16);
      } else if (this.showSearchPanel && this.searchQuery.trim().length > 0) {
        this.buildSearchResults();
      } else if (this.getDisplayChats().length === 0) {
        Text($r('app.string.chat_empty'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      } else {
        List() {
          ForEach(this.getDisplayChats(), (c: Chat) => {
            ListItem() {
              Column() {
                this.ChatRowContent(c);
              }
              .onClick(() => {
                this.onChatClick(c);
              });
            }
            .height(64)
            .swipeAction({
              end: {
                builder: (): void => {
                  this.SwipeEndRow(c);
                },
                actionAreaDistance: 168
              }
            });
          }, (c: Chat) => c.id
            + '_' + String(c.lastSendTime)
            + '_' + String(c.unreadCount)
            + '_' + String(c.isTop)
            + '_' + String(c.isDnd)
            + '_' + String(this.listSwipeEpoch));
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%');
  }

  @Builder
  SearchMessageResultRow(merged: ChatMessageSearchResult, raw: ChatMessageSearchResult) {
    Row() {
      AvatarImage({ url: merged.headImage, name: merged.showName, avatarSize: BoxImDimens.Avatar.sm })
        .margin({ right: BoxImDimens.Spacing.sm });
      Column() {
        Row() {
          Text(merged.showName)
            .fontSize(15)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1);
          Text(this.getStr($r('app.string.search_related_count')).replace('%d', String(merged.matchCount)))
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'));
        }
        .width('100%');
        Text(transformEmojiCodes(merged.previewText))
          .fontSize(12)
          .fontColor($r('app.color.text_tertiary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: BoxImDimens.Spacing.xxs });
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start);
    }
    .width('100%')
    .padding(12)
    .backgroundColor($r('app.color.background_white'))
    .margin({ bottom: 4 })
    .onClick(() => {
      this.onNavigateToMessage(raw.chatId, raw.messageId);
    });
  }

  @Builder
  buildSearchResults() {
    Scroll() {
      Column() {
        if (this.isSearching) {
          Text($r('app.string.loading'))
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .padding(16);
        } else {
          if (this.getDisplayChats().length > 0) {
            this.SearchSectionTitle($r('app.string.search_session'));
            ForEach(this.getDisplayChats(), (c: Chat) => {
              Row() {
                AvatarImage({ url: c.headImage, name: c.showName, avatarSize: BoxImDimens.Avatar.sm })
                  .margin({ right: BoxImDimens.Spacing.sm });
                Column() {
                  Text(c.showName)
                    .fontSize(15)
                    .fontColor($r('app.color.text_primary'));
                  Text($r('app.string.search_session_match'))
                    .fontSize(12)
                    .fontColor($r('app.color.text_tertiary'));
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1);
              }
              .width('100%')
              .padding(12)
              .backgroundColor($r('app.color.background_white'))
              .onClick(() => {
                this.onChatClick(c);
              });
            }, (c: Chat) => 's_' + c.id + '_' + String(c.lastSendTime) + '_' + String(c.unreadCount));
          }
          if (this.messageSearchResults.length > 0) {
            this.SearchSectionTitle($r('app.string.search_records'));
            ForEach(this.messageSearchResults, (raw: ChatMessageSearchResult) => {
              this.SearchMessageResultRow(this.messageSearchRowDisplay(raw), raw);
            }, (raw: ChatMessageSearchResult) => `${raw.chatId}_${raw.messageId}_${raw.sendTime}`);
          }
          if (!this.isSearching && this.getDisplayChats().length === 0 && this.messageSearchResults.length === 0) {
            Text(this.getStr($r('app.string.search_no_result')).replace('%s', this.searchQuery.trim()))
              .fontSize(14)
              .fontColor($r('app.color.text_tertiary'))
              .padding(24);
          }
        }
      }
      .width('100%');
    }
    .layoutWeight(1)
    .width('100%')
    .height('100%');
  }
}
