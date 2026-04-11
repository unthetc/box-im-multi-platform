
import { ChatListPage } from './chat/ChatListPage';
import { FriendListPage } from './friend/FriendListPage';
import { GroupListPage } from './group/GroupListPage';
import { CreateGroupPage } from './group/CreateGroupPage';
import { GroupInfoPage } from './group/GroupInfoPage';
import { ProfilePage } from './profile/ProfilePage';
import { ChatBoxPage } from './chat/ChatBoxPage';
import { CallPage } from '../feature/rtc/presentation/CallPage';
import { RtcCallManager, registerRtcMessageHandler } from '../feature/rtc/domain/RtcCallManager';
import type { Chat } from '../core/domain/model/Chat';
import { ChatType } from '../core/domain/model/Chat';
import type { CallInfo } from '../feature/rtc/domain/RtcCallManager';
import type { Group } from '../core/domain/model/Group';
import { GlobalStateManager, type OpenChatRequestPayload, type OpenGroupInfoRequestPayload } from '../core/common/state/GlobalStateManager';
import { TokenManager } from '../core/common/manager/TokenManager';
import { WebSocketManager } from '../core/network/websocket/WebSocketManager';
import { chatRepository } from '../feature/chat/data/repository/ChatRepositoryImpl';
import { setPendingScrollToMessageId } from './chat/ChatNavigationPending';
import { takePendingNavigationFromPush } from '../core/common/push/PendingPushNavigation';
import { hideCallFloatWindow } from '../feature/rtc/system/FloatCallWindowManager';
import { showCallFloatWindow } from '../feature/rtc/system/FloatCallWindowManager';
import type common from '@ohos.app.ability.common';
import { takePendingRtcAction } from '../feature/rtc/system/PendingRtcAction';
import { cancelIncomingCallNotification } from '../feature/rtc/system/RtcIncomingNotification';
import { Routes } from '../core/navigation/Routes';
import { log } from '../core/common/util/Logger';
import { KeyboardAvoidMode } from '@kit.ArkUI';

interface IMainResourceManager {
  getStringSync(resId: number): string;
}

interface IMainContextWithRm {
  resourceManager?: IMainResourceManager;
}


interface IMainPromptMenuResult {
  index: number;
}

@Component
export struct MainPage {
  @State currentIndex: number = 0;
  @State showChatBox: boolean = false;
  @State currentChat: Chat | null = null;
  @State currentCall: CallInfo | null = null;
  @State callFloating: boolean = false;
  @State rtcDurationTick: number = 0;
  @State groupTabSubView: 'list' | 'create' | 'info' = 'list';
  @State groupTabSelectedGroupId: number = 0;
  @State groupInfoReturnToChat: boolean = false;
  private groupInfoReturnChatId: string = '';
  @State messageTabBadge: number = 0;
  @State friendTabBadge: number = 0;
  
  @State tabsEpoch: number = 0;
  
  @State showChatSearch: boolean = false;
  @State chatSearchQuery: string = '';
  @State showChatPlusMenu: boolean = false;
  
  @State showFriendSearch: boolean = false;
  @State friendSearchQuery: string = '';
  
  @State showGroupSearch: boolean = false;
  @State groupSearchQuery: string = '';
  
  @State chatListPatchSignal: number = 0;
  private resManager: IMainResourceManager | null = null;
  private durationTimerId: number = -1;
  private readonly onUnreadTabSync: () => void = (): void => {
    this.messageTabBadge = GlobalStateManager.getTotalUnreadCount();
    log('Unread', `MainPage.onUnreadTabSync badge=${this.messageTabBadge}`);
    this.tabsEpoch++;
  };
  private readonly onFriendTabSync: () => void = (): void => {
    this.friendTabBadge = GlobalStateManager.getFriendRequestBadgeCount();
    this.tabsEpoch++;
  };
  private readonly onMainChatUpdated: (chatId: string) => void = (_chatId: string): void => {
    this.chatListPatchSignal++;
  };

  private readonly openChatRequestHandler = (p: OpenChatRequestPayload): void => {
    void (async (): Promise<void> => {
      let found: Chat | null = null;
      const list = await chatRepository.getChats();
      for (let i = 0; i < list.length; i++) {
        if (list[i].id === p.chatId) {
          found = list[i];
          break;
        }
      }
      if (found == null) {
        found = await chatRepository.getChat(p.chatId);
      }
      if (found != null) {
        this.currentChat = found;
        this.showChatBox = true;
        this.currentIndex = 0;
        if (p.messageId > 0) {
          setPendingScrollToMessageId(p.messageId);
        }
      }
    })();
  };

  private readonly openGroupInfoRequestHandler = (p: OpenGroupInfoRequestPayload): void => {
    if (p.groupId <= 0) return;
    this.groupTabSelectedGroupId = p.groupId;
    this.groupTabSubView = 'info';
    this.groupInfoReturnToChat = p.fromChat === true;
    
    this.groupInfoReturnChatId = (p.fromChat === true && this.currentChat != null) ? this.currentChat.id : '';
    this.showChatBox = false;
    this.currentIndex = 2;
  };

  private callStateCb: (info: CallInfo | null) => void = (info: CallInfo | null) => {
    this.currentCall = info;
    if (info == null) {
      void hideCallFloatWindow();
      this.callFloating = false;
    }
    if (info && info.state === 'connected') {
      if (this.durationTimerId < 0) {
        const timerId = setInterval(() => {
          this.rtcDurationTick++;
        }, 1000);
        this.durationTimerId = typeof timerId === 'number' ? timerId : -1;
      }
    } else {
      if (this.durationTimerId >= 0) {
        clearInterval(this.durationTimerId);
        this.durationTimerId = -1;
      }
      this.rtcDurationTick = 0;
    }
  };

  private scheduleMainShellInit(): void {
    setTimeout((): void => {
      GlobalStateManager.notifyRefreshChats();
      GlobalStateManager.notifyRefreshFriends();
      GlobalStateManager.notifyRefreshGroups();
      void GlobalStateManager.refreshFriendRequestBadgeFromServer();
      
      void chatRepository.getChats().then((list: Chat[]) => {
        let sum = 0;
        for (let i = 0; i < list.length; i++) {
          sum += list[i].unreadCount;
        }
        GlobalStateManager.setTotalUnreadCount(sum);
      });
    }, 0);
  }

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  private onPlusMenuClick(action: 'addFriend' | 'createGroup' | 'scan' | 'system'): void {
    this.showChatPlusMenu = false;
    if (action === 'addFriend') {
      try {
        this.getUIContext().getRouter().pushUrl({ url: Routes.FRIEND_ADD });
      } catch {
      }
    } else if (action === 'createGroup') {
      this.currentIndex = 2;
      this.groupTabSubView = 'create';
    } else if (action === 'scan') {
      try {
        this.getUIContext().getRouter().pushUrl({ url: Routes.SCAN_PLACEHOLDER });
      } catch {
      }
    } else if (action === 'system') {
      try {
        this.getUIContext().getRouter().pushUrl({ url: Routes.CHAT_SYSTEM });
      } catch {
      }
    }
  }

  aboutToAppear(): void {
    const host = this.getUIContext().getHostContext();
    if (host) {
      const withRm = host as IMainContextWithRm;
      this.resManager = withRm.resourceManager ?? null;
    }
    GlobalStateManager.addOpenChatRequestListener(this.openChatRequestHandler);
    GlobalStateManager.addOpenGroupInfoRequestListener(this.openGroupInfoRequestHandler);
    GlobalStateManager.addOpenGroupCallListener(this.openGroupCallFromIncoming);
    GlobalStateManager.addOpenPrivateCallListener(this.openPrivateCallFromIncoming);
    GlobalStateManager.addRtcFloatExpandListener(this.onRtcFloatExpand);
    GlobalStateManager.addTotalUnreadListener(this.onUnreadTabSync);
    GlobalStateManager.addFriendRequestBadgeListener(this.onFriendTabSync);
    GlobalStateManager.addChatUpdatedListener(this.onMainChatUpdated);
    this.messageTabBadge = GlobalStateManager.getTotalUnreadCount();
    this.friendTabBadge = GlobalStateManager.getFriendRequestBadgeCount();

    
    try {
      this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
    } catch {
    }

    const at = TokenManager.getAccessToken();
    if (at.length > 0) {
      log('WS', `MainPage.connect tokenLen=${at.length}`);
      WebSocketManager.connect(at);
    } else {
      log('WS', 'MainPage.connect skipped (no token)');
    }
    registerRtcMessageHandler();
    RtcCallManager.addStateListener(this.callStateCb);
    this.scheduleMainShellInit();
    log('UI', 'MainPage.scheduleMainShellInit');

    const nav = takePendingNavigationFromPush();
    if (nav.chatId.length > 0) {
      this.openChatRequestHandler({ chatId: nav.chatId, messageId: nav.messageId });
    }

    const rtcAction = takePendingRtcAction();
    if (rtcAction === 'accept') {
      cancelIncomingCallNotification();
      RtcCallManager.accept();
    } else if (rtcAction === 'hangup') {
      cancelIncomingCallNotification();
      RtcCallManager.hangup();
    }
  }

  aboutToDisappear(): void {
    GlobalStateManager.removeOpenChatRequestListener(this.openChatRequestHandler);
    GlobalStateManager.removeOpenGroupInfoRequestListener(this.openGroupInfoRequestHandler);
    GlobalStateManager.removeOpenGroupCallListener(this.openGroupCallFromIncoming);
    GlobalStateManager.removeOpenPrivateCallListener(this.openPrivateCallFromIncoming);
    GlobalStateManager.removeRtcFloatExpandListener(this.onRtcFloatExpand);
    GlobalStateManager.removeTotalUnreadListener(this.onUnreadTabSync);
    GlobalStateManager.removeFriendRequestBadgeListener(this.onFriendTabSync);
    GlobalStateManager.removeChatUpdatedListener(this.onMainChatUpdated);
    RtcCallManager.removeStateListener(this.callStateCb);
    if (this.durationTimerId >= 0) {
      clearInterval(this.durationTimerId);
    }
  }

  private readonly openGroupCallFromIncoming = (): void => {
    const s = GlobalStateManager.getIncomingGroupCallSnapshot();
    if (s == null || s.groupId <= 0) {
      return;
    }
    this.getUIContext().getRouter().pushUrl({
      url: Routes.GROUP_CALL,
      params: {
        fromIncoming: '1',
        groupId: String(s.groupId),
        mode: 'video'
      }
    });
  };

  private readonly openPrivateCallFromIncoming = (): void => {
    const c = RtcCallManager.getCurrentCall();
    if (c == null || c.isGroup || !c.isIncoming) {
      return;
    }
    try {
      this.getUIContext().getRouter().pushUrl({
        url: Routes.PRIVATE_CALL,
        params: {
          fromIncoming: '1',
          userId: String(c.targetId),
          userName: String(c.targetName ?? ''),
          avatar: String(c.targetAvatar ?? ''),
          mode: String(c.mode)
        }
      });
    } catch {
    }
  };

  private readonly onRtcFloatExpand = (): void => {
    this.callFloating = false;
  };

  
  @Builder
  TabBuilder(title: Resource, slot: number, tabSymbol: Resource) {
    Column({ space: 2 }) {
      
      Stack({ alignContent: Alignment.Center }) {
        SymbolGlyph(tabSymbol)
          .fontSize(22)
          .fontColor([this.currentIndex === slot ? $r('app.color.tab_selected') : $r('app.color.tab_unselected')])
          .align(Alignment.Center);
        if ((slot === 0 && this.messageTabBadge > 0) || (slot === 1 && this.friendTabBadge > 0)) {
          if ((slot === 0 && this.messageTabBadge > 99) || (slot === 1 && this.friendTabBadge > 99)) {
            Text($r('app.string.badge_overflow'))
              .fontSize(8)
              .fontColor($r('app.color.badge_text'))
              .backgroundColor($r('app.color.badge_background'))
              .padding({ left: 3, right: 3, top: 1, bottom: 1 })
              .borderRadius(7)
              .align(Alignment.TopEnd)
              
              .margin({ top: 0, right: 0 })
              .translate({ x: 6, y: -4 });
          } else {
            Text(String(slot === 0 ? this.messageTabBadge : this.friendTabBadge))
              .fontSize(8)
              .fontColor($r('app.color.badge_text'))
              .backgroundColor($r('app.color.badge_background'))
              .padding({ left: 3, right: 3, top: 1, bottom: 1 })
              .borderRadius(7)
              .align(Alignment.TopEnd)
              .margin({ top: 0, right: 0 })
              .translate({ x: 6, y: -4 });
          }
        }
      }
      
      .width(44)
      .height(34)
      .align(Alignment.Center);
      Text(title)
        .fontSize(11)
        .fontColor(this.currentIndex === slot ? $r('app.color.tab_selected') : $r('app.color.tab_unselected'));
    }
    
    .layoutWeight(1)
    .width(0)
    .height(52)
    .padding({ top: 6, bottom: 6 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      this.currentIndex = slot;
    })
    .key(`${slot}_${this.messageTabBadge}_${this.friendTabBadge}_${this.currentIndex}`);
  }

  @Builder
  BottomTabBar() {
    Row() {
      this.TabBuilder($r('app.string.tab_message'), 0, $r('sys.symbol.message'));
      this.TabBuilder($r('app.string.tab_friend'), 1, $r('sys.symbol.person_2'));
      this.TabBuilder($r('app.string.tab_group'), 2, $r('sys.symbol.person_3'));
      this.TabBuilder($r('app.string.tab_mine'), 3, $r('sys.symbol.person'));
    }
    .width('100%')
    .height(52)
    .backgroundColor($r('app.color.background_white'))
    
    .key(`bottom_${this.messageTabBadge}_${this.friendTabBadge}_${this.currentIndex}`);
  }

  @Builder
  MainContentArea() {
    if (this.currentIndex === 0) {
      ChatListPage({
        showToolbar: false,
        chatListPatchSignal: this.chatListPatchSignal,
        showSearchPanel: this.showChatSearch,
        searchQuery: this.chatSearchQuery,
        onChatClick: (c: Chat) => {
          this.currentChat = c;
          this.showChatBox = true;
        },
        onSearchQueryChange: (v: string) => {
          this.chatSearchQuery = v;
        },
        onNavigateToMessage: (chatId: string, messageId: number) => {
          void (async (): Promise<void> => {
            let found: Chat | null = null;
            const list = await chatRepository.getChats();
            for (let i = 0; i < list.length; i++) {
              if (list[i].id === chatId) {
                found = list[i];
                break;
              }
            }
            if (found == null) {
              found = await chatRepository.getChat(chatId);
            }
            if (found != null) {
              this.currentChat = found;
              this.showChatBox = true;
              this.currentIndex = 0;
              this.showChatSearch = false;
              this.chatSearchQuery = '';
              if (messageId > 0) {
                setPendingScrollToMessageId(messageId);
              }
            }
          })();
        }
      });
    } else if (this.currentIndex === 1) {
      FriendListPage({
        showToolbar: false,
        showSearchPanel: this.showFriendSearch,
        searchQuery: this.friendSearchQuery,
        onOpenChat: (chat: Chat) => {
          this.currentChat = chat;
          this.showChatBox = true;
        }
      });
    } else if (this.currentIndex === 2) {
      if (this.groupTabSubView === 'create') {
        CreateGroupPage({
          onBack: () => {
            this.groupTabSubView = 'list';
          },
          onCreated: (_g: Group) => {
            this.groupTabSubView = 'list';
            GlobalStateManager.notifyRefreshGroups();
          }
        });
      } else if (this.groupTabSubView === 'info') {
        GroupInfoPage({
          groupId: this.groupTabSelectedGroupId,
          onBack: () => {
            if (this.groupInfoReturnToChat && this.currentChat != null && this.currentChat.type === ChatType.GROUP
              && (this.groupInfoReturnChatId.length === 0 || this.currentChat.id === this.groupInfoReturnChatId)) {
              
              this.groupTabSubView = 'list';
              this.showChatBox = true;
              this.currentIndex = 0;
            } else {
              this.groupTabSubView = 'list';
            }
          },
          onOpenChat: (groupId: number, showName: string) => {
            this.currentChat = {
              id: `group_${groupId}`,
              type: ChatType.GROUP,
              targetId: groupId,
              showName,
              headImage: null,
              lastContent: null,
              lastSendTime: 0,
              unreadCount: 0,
              isDnd: false,
              isTop: false,
              atMe: false,
              atAll: false
            };
            this.showChatBox = true;
            this.groupTabSubView = 'list';
          }
        });
      } else {
        GroupListPage({
          showToolbar: false,
          showSearchPanel: this.showGroupSearch,
          searchQuery: this.groupSearchQuery,
          onOpenChat: (chat: Chat) => {
            this.currentChat = chat;
            this.showChatBox = true;
          },
          onOpenCreate: () => {
            this.groupTabSubView = 'create';
          },
          onOpenGroupInfo: (groupId: number) => {
            this.groupTabSelectedGroupId = groupId;
            this.groupTabSubView = 'info';
            this.groupInfoReturnToChat = false;
          }
        });
      }
    } else {
      ProfilePage();
    }
  }

  @Builder
  MainTopBar() {
    if (this.currentIndex === 0) {
      Row({ space: 4 }) {
        Text($r('app.string.tab_message'))
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1);
        Button({ type: ButtonType.Circle, stateEffect: true }) {
          SymbolGlyph(this.showChatSearch ? $r('sys.symbol.xmark') : $r('sys.symbol.magnifyingglass'))
            .fontSize(22)
            .fontColor([$r('app.color.text_primary')]);
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.showChatSearch = !this.showChatSearch;
          if (!this.showChatSearch) {
            this.chatSearchQuery = '';
          }
        });
        Button({ type: ButtonType.Circle, stateEffect: true }) {
          SymbolGlyph($r('sys.symbol.plus'))
            .fontSize(22)
            .fontColor([$r('app.color.text_primary')]);
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.showChatPlusMenu = !this.showChatPlusMenu;
        });
      }
      .width('100%')
      .padding({ left: 12, right: 8, top: 8, bottom: 4 });
    } else if (this.currentIndex === 1) {
      if (this.showFriendSearch) {
        Row({ space: 8 }) {
          TextInput({ placeholder: $r('app.string.friend_search_hint'), text: this.friendSearchQuery })
            .layoutWeight(1)
            .height(40)
            .onChange((v: string) => {
              this.friendSearchQuery = v;
            });
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(20)
              .fontColor([$r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.showFriendSearch = false;
            this.friendSearchQuery = '';
          });
        }
        .width('100%')
        .padding({ left: 12, right: 8, top: 8, bottom: 4 });
      } else {
        Row({ space: 4 }) {
          Text($r('app.string.tab_friend'))
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1);
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(22)
              .fontColor([$r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.showFriendSearch = true;
          });
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.plus'))
              .fontSize(22)
              .fontColor([$r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: Routes.FRIEND_ADD });
          });
        }
        .width('100%')
        .padding({ left: 12, right: 8, top: 8, bottom: 4 });
      }
    } else if (this.currentIndex === 2 && this.groupTabSubView === 'list') {
      if (this.showGroupSearch) {
        Row({ space: 8 }) {
          TextInput({ placeholder: $r('app.string.group_search_hint'), text: this.groupSearchQuery })
            .layoutWeight(1)
            .height(40)
            .onChange((v: string) => {
              this.groupSearchQuery = v;
            });
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(20)
              .fontColor([$r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.showGroupSearch = false;
            this.groupSearchQuery = '';
          });
        }
        .width('100%')
        .padding({ left: 12, right: 8, top: 8, bottom: 4 });
      } else {
        Row({ space: 4 }) {
          Text($r('app.string.tab_group'))
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1);
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(22)
              .fontColor([$r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.showGroupSearch = true;
          });
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph($r('sys.symbol.plus'))
              .fontSize(22)
              .fontColor([$r('app.color.text_primary')]);
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.groupTabSubView = 'create';
          });
        }
        .width('100%')
        .padding({ left: 12, right: 8, top: 8, bottom: 4 });
      }
    } else if (this.currentIndex === 3) {
      Row() {
        Text($r('app.string.tab_mine'))
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1);
      }
      .width('100%')
      .padding({ left: 12, right: 8, top: 8, bottom: 4 });
    }
  }

  build() {
    Stack() {
      if (this.showChatBox && this.currentChat) {
        ChatBoxPage({
          chat: this.currentChat,
          onBack: () => {
            this.showChatBox = false;
          },
          onOpenChatInfo: () => {
            const c = this.currentChat;
            if (c == null) {
              return;
            }
            if (c.type === ChatType.PRIVATE) {
              this.getUIContext().getRouter().pushUrl({
                url: Routes.USER_INFO,
                params: { userId: String(c.targetId) }
              });
            } else if (c.type === ChatType.GROUP) {
              this.groupTabSelectedGroupId = c.targetId;
              this.groupTabSubView = 'info';
              
              this.groupInfoReturnToChat = true;
              this.groupInfoReturnChatId = c.id;
              this.showChatBox = false;
              this.currentIndex = 2;
            }
          }
        });
      } else {
        Column() {
          if (this.currentIndex !== 2 || this.groupTabSubView === 'list') {
            this.MainTopBar();
          }
          Column() {
            this.MainContentArea();
          }
          .layoutWeight(1)
          .width('100%');

          this.BottomTabBar();
        }
        .width('100%')
        .height('100%');
      }

      if (this.currentIndex === 0 && this.showChatPlusMenu) {
        
        Stack({ alignContent: Alignment.TopEnd }) {
          Column() {
            Button($r('app.string.add_friend'))
              .fontSize(14)
              .width('100%')
              .fontColor($r('app.color.text_primary'))
              .backgroundColor(Color.Transparent)
              .onClick(() => { this.onPlusMenuClick('addFriend'); });
            Divider().strokeWidth(0.5).color($r('app.color.divider'));
            Button($r('app.string.create_group'))
              .fontSize(14)
              .width('100%')
              .fontColor($r('app.color.text_primary'))
              .backgroundColor(Color.Transparent)
              .onClick(() => { this.onPlusMenuClick('createGroup'); });
            Divider().strokeWidth(0.5).color($r('app.color.divider'));
            Button($r('app.string.scan'))
              .fontSize(14)
              .width('100%')
              .fontColor($r('app.color.text_primary'))
              .backgroundColor(Color.Transparent)
              .onClick(() => { this.onPlusMenuClick('scan'); });
            Divider().strokeWidth(0.5).color($r('app.color.divider'));
            Button($r('app.string.system_message'))
              .fontSize(14)
              .width('100%')
              .fontColor($r('app.color.text_primary'))
              .backgroundColor(Color.Transparent)
              .onClick(() => { this.onPlusMenuClick('system'); });
          }
          .width(180)
          .backgroundColor($r('app.color.background_white'))
          .borderRadius(12)
          .margin({ top: 56, right: 12 })
          ;
        }
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.showChatPlusMenu = false;
        });
      }

      if (this.currentCall != null && this.currentCall.isGroup !== true) {
        CallPage({
          callInfo: this.currentCall,
          durationTick: this.rtcDurationTick,
          isFloating: this.callFloating,
          onAccept: () => {
            RtcCallManager.accept();
          },
          onHangup: () => {
            RtcCallManager.hangup();
          },
          onExpand: () => {
            this.callFloating = false;
            RtcCallManager.setShowFloating(false);
          },
          onMinimize: () => {
            this.callFloating = true;
            RtcCallManager.setShowFloating(true);
            const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext | null;
            if (ctx) {
              void showCallFloatWindow(ctx);
            }
          }
        });
      }
    }
    .width('100%')
    .height('100%');
  }
}
