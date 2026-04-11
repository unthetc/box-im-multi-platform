
import type { Message } from '../../domain/model/Message';
import type { Chat } from '../../domain/model/Chat';
import { friendRepository } from '../../../feature/friend/data/repository/FriendRepositoryImpl';
import { TokenManager } from '../manager/TokenManager';
import { log } from '../util/Logger';

type RefreshChatsCallback = () => void;
type ChatUpdatedCallback = (chatId: string) => void;
export interface RtcMessagePayload {
  type: number;
  sendId: number;
  recvId?: number;
  groupId?: number;
  content?: string;
  sendNickName?: string;
  headImage?: string | null;
  selfSend?: boolean;
}

export interface NewChatMessagePayload {
  chatId: string;
  message: Message;
  chat?: Chat;
}


export interface OpenChatRequestPayload {
  chatId: string;
  messageId: number;
}


export interface OpenGroupInfoRequestPayload {
  groupId: number;
  
  fromChat?: boolean;
}


export interface IncomingGroupCallSnapshot {
  groupId: number;
  inviterId: number;
  inviterName: string;
  inviterAvatar: string | null;
  memberInfosJson: string | undefined;
}


export interface FriendOnlineStatusPayload {
  userId: number;
  online: boolean;
}

class GlobalStateManagerImpl {
  private totalUnreadCount: number = 0;
  private totalUnreadListeners: (() => void)[] = [];
  private friendRequestBadgeCount: number = 0;
  private friendRequestBadgeListeners: (() => void)[] = [];
  private refreshChatsListeners: RefreshChatsCallback[] = [];
  private chatUpdatedListeners: ChatUpdatedCallback[] = [];
  
  private chatUpdatedIdQueue: string[] = [];
  private refreshFriendsListeners: RefreshChatsCallback[] = [];
  private refreshGroupsListeners: RefreshChatsCallback[] = [];
  private refreshUserInfoListeners: RefreshChatsCallback[] = [];
  private rtcMessageListeners: ((payload: RtcMessagePayload) => void)[] = [];
  private rtcFloatExpandListeners: (() => void)[] = [];
  private newChatMessageListeners: ((payload: NewChatMessagePayload) => void)[] = [];
  private openChatRequestListeners: ((payload: OpenChatRequestPayload) => void)[] = [];
  private openGroupInfoRequestListeners: ((payload: OpenGroupInfoRequestPayload) => void)[] = [];
  
  private callBusy: boolean = false;
  private incomingGroupCallSnapshot: IncomingGroupCallSnapshot | null = null;
  private openGroupCallListeners: (() => void)[] = [];
  private openPrivateCallListeners: (() => void)[] = [];
  private friendOnlineStatusListeners: ((payload: FriendOnlineStatusPayload) => void)[] = [];

  setCallBusy(busy: boolean): void {
    this.callBusy = busy;
  }

  isCallBusy(): boolean {
    return this.callBusy;
  }

  stashIncomingGroupCall(snapshot: IncomingGroupCallSnapshot): void {
    this.incomingGroupCallSnapshot = snapshot;
  }

  getIncomingGroupCallSnapshot(): IncomingGroupCallSnapshot | null {
    return this.incomingGroupCallSnapshot;
  }

  clearIncomingGroupCallSnapshot(): void {
    this.incomingGroupCallSnapshot = null;
  }

  addOpenGroupCallListener(cb: () => void): void {
    if (this.openGroupCallListeners.indexOf(cb) < 0) {
      this.openGroupCallListeners.push(cb);
    }
  }

  removeOpenGroupCallListener(cb: () => void): void {
    const i = this.openGroupCallListeners.indexOf(cb);
    if (i >= 0) {
      this.openGroupCallListeners.splice(i, 1);
    }
  }

  emitOpenGroupCall(): void {
    this.openGroupCallListeners.forEach(v => v());
  }

  addOpenPrivateCallListener(cb: () => void): void {
    if (this.openPrivateCallListeners.indexOf(cb) < 0) {
      this.openPrivateCallListeners.push(cb);
    }
  }

  removeOpenPrivateCallListener(cb: () => void): void {
    const i = this.openPrivateCallListeners.indexOf(cb);
    if (i >= 0) {
      this.openPrivateCallListeners.splice(i, 1);
    }
  }

  emitOpenPrivateCall(): void {
    this.openPrivateCallListeners.forEach(v => v());
  }

  addFriendOnlineStatusListener(cb: (payload: FriendOnlineStatusPayload) => void): void {
    if (this.friendOnlineStatusListeners.indexOf(cb) < 0) {
      this.friendOnlineStatusListeners.push(cb);
    }
  }

  removeFriendOnlineStatusListener(cb: (payload: FriendOnlineStatusPayload) => void): void {
    const i = this.friendOnlineStatusListeners.indexOf(cb);
    if (i >= 0) {
      this.friendOnlineStatusListeners.splice(i, 1);
    }
  }

  emitFriendOnlineStatus(payload: FriendOnlineStatusPayload): void {
    this.friendOnlineStatusListeners.forEach(v => v(payload));
  }

  getTotalUnreadCount(): number {
    return this.totalUnreadCount;
  }

  setTotalUnreadCount(count: number): void {
    if (this.totalUnreadCount === count) {
      return;
    }
    this.totalUnreadCount = count;
    log('Unread', `setTotalUnreadCount=${count}`);
    this.totalUnreadListeners.forEach(cb => cb());
  }

  addTotalUnreadListener(cb: () => void): void {
    if (this.totalUnreadListeners.indexOf(cb) < 0) {
      this.totalUnreadListeners.push(cb);
    }
  }

  removeTotalUnreadListener(cb: () => void): void {
    const i = this.totalUnreadListeners.indexOf(cb);
    if (i >= 0) {
      this.totalUnreadListeners.splice(i, 1);
    }
  }

  getFriendRequestBadgeCount(): number {
    return this.friendRequestBadgeCount;
  }

  setFriendRequestBadgeCount(count: number): void {
    if (this.friendRequestBadgeCount === count) {
      return;
    }
    this.friendRequestBadgeCount = count;
    this.friendRequestBadgeListeners.forEach(cb => cb());
  }

  addFriendRequestBadgeListener(cb: () => void): void {
    if (this.friendRequestBadgeListeners.indexOf(cb) < 0) {
      this.friendRequestBadgeListeners.push(cb);
    }
  }

  removeFriendRequestBadgeListener(cb: () => void): void {
    const i = this.friendRequestBadgeListeners.indexOf(cb);
    if (i >= 0) {
      this.friendRequestBadgeListeners.splice(i, 1);
    }
  }

  
  async refreshFriendRequestBadgeFromServer(): Promise<void> {
    if (!TokenManager.isLoggedIn()) {
      return;
    }
    try {
      const requests = await friendRepository.getRequestList();
      const uid = TokenManager.getUserId();
      let n = 0;
      for (let i = 0; i < requests.length; i++) {
        const r = requests[i];
        
        if ((r.status === 1 || r.status === 0) && r.receiverId === uid) {
          n++;
        }
      }
      this.setFriendRequestBadgeCount(n);
    } catch {
    }
  }

  addRefreshChatsListener(cb: RefreshChatsCallback): void {
    if (this.refreshChatsListeners.indexOf(cb) < 0) {
      this.refreshChatsListeners.push(cb);
    }
  }

  addChatUpdatedListener(cb: ChatUpdatedCallback): void {
    if (this.chatUpdatedListeners.indexOf(cb) < 0) {
      this.chatUpdatedListeners.push(cb);
    }
  }

  removeChatUpdatedListener(cb: ChatUpdatedCallback): void {
    const i = this.chatUpdatedListeners.indexOf(cb);
    if (i >= 0) {
      this.chatUpdatedListeners.splice(i, 1);
    }
  }

  notifyChatUpdated(chatId: string): void {
    const id = (chatId ?? '').trim();
    if (id.length === 0) return;
    this.chatUpdatedIdQueue.push(id);
    this.chatUpdatedListeners.forEach(cb => cb(id));
  }

  
  takePendingChatUpdatedIds(): string[] {
    const q = this.chatUpdatedIdQueue;
    this.chatUpdatedIdQueue = [];
    const out: string[] = [];
    for (let i = 0; i < q.length; i++) {
      const id = q[i];
      let dup = false;
      for (let j = 0; j < out.length; j++) {
        if (out[j] === id) {
          dup = true;
          break;
        }
      }
      if (!dup) {
        out.push(id);
      }
    }
    return out;
  }

  removeRefreshChatsListener(cb: RefreshChatsCallback): void {
    const i = this.refreshChatsListeners.indexOf(cb);
    if (i >= 0) {
      this.refreshChatsListeners.splice(i, 1);
    }
  }

  private refreshChatsThrottleTimer: number = -1;

  notifyRefreshChats(): void {
    if (this.refreshChatsThrottleTimer >= 0) return;
    this.refreshChatsThrottleTimer = setTimeout(() => {
      this.refreshChatsThrottleTimer = -1;
      this.refreshChatsListeners.forEach(cb => cb());
    }, 300) as number;
  }

  notifyRefreshChatsImmediate(): void {
    if (this.refreshChatsThrottleTimer >= 0) {
      clearTimeout(this.refreshChatsThrottleTimer);
      this.refreshChatsThrottleTimer = -1;
    }
    this.refreshChatsListeners.forEach(cb => cb());
  }

  addRefreshFriendsListener(cb: RefreshChatsCallback): void {
    if (this.refreshFriendsListeners.indexOf(cb) < 0) {
      this.refreshFriendsListeners.push(cb);
    }
  }

  removeRefreshFriendsListener(cb: RefreshChatsCallback): void {
    const i = this.refreshFriendsListeners.indexOf(cb);
    if (i >= 0) {
      this.refreshFriendsListeners.splice(i, 1);
    }
  }

  notifyRefreshFriends(): void {
    this.refreshFriendsListeners.forEach(cb => cb());
    void this.refreshFriendRequestBadgeFromServer();
  }

  addRefreshGroupsListener(cb: RefreshChatsCallback): void {
    if (this.refreshGroupsListeners.indexOf(cb) < 0) {
      this.refreshGroupsListeners.push(cb);
    }
  }

  removeRefreshGroupsListener(cb: RefreshChatsCallback): void {
    const i = this.refreshGroupsListeners.indexOf(cb);
    if (i >= 0) {
      this.refreshGroupsListeners.splice(i, 1);
    }
  }

  notifyRefreshGroups(): void {
    this.refreshGroupsListeners.forEach(cb => cb());
  }

  addRefreshUserInfoListener(cb: RefreshChatsCallback): void {
    if (this.refreshUserInfoListeners.indexOf(cb) < 0) {
      this.refreshUserInfoListeners.push(cb);
    }
  }

  removeRefreshUserInfoListener(cb: RefreshChatsCallback): void {
    const i = this.refreshUserInfoListeners.indexOf(cb);
    if (i >= 0) {
      this.refreshUserInfoListeners.splice(i, 1);
    }
  }

  notifyRefreshUserInfo(): void {
    this.refreshUserInfoListeners.forEach(v => v());
  }

  addRtcMessageListener(cb: (payload: RtcMessagePayload) => void): void {
    if (this.rtcMessageListeners.indexOf(cb) < 0) {
      this.rtcMessageListeners.push(cb);
    }
  }

  removeRtcMessageListener(cb: (payload: RtcMessagePayload) => void): void {
    const i = this.rtcMessageListeners.indexOf(cb);
    if (i >= 0) {
      this.rtcMessageListeners.splice(i, 1);
    }
  }

  emitRtcMessage(payload: RtcMessagePayload): void {
    this.rtcMessageListeners.forEach(cb => cb(payload));
  }

  addRtcFloatExpandListener(cb: () => void): void {
    if (this.rtcFloatExpandListeners.indexOf(cb) < 0) {
      this.rtcFloatExpandListeners.push(cb);
    }
  }

  removeRtcFloatExpandListener(cb: () => void): void {
    const i = this.rtcFloatExpandListeners.indexOf(cb);
    if (i >= 0) {
      this.rtcFloatExpandListeners.splice(i, 1);
    }
  }

  emitRtcFloatExpand(): void {
    this.rtcFloatExpandListeners.forEach(cb => cb());
  }

  addNewChatMessageListener(cb: (payload: NewChatMessagePayload) => void): void {
    if (this.newChatMessageListeners.indexOf(cb) < 0) {
      this.newChatMessageListeners.push(cb);
    }
  }

  removeNewChatMessageListener(cb: (payload: NewChatMessagePayload) => void): void {
    const i = this.newChatMessageListeners.indexOf(cb);
    if (i >= 0) this.newChatMessageListeners.splice(i, 1);
  }

  emitNewChatMessage(payload: NewChatMessagePayload): void {
    this.newChatMessageListeners.forEach(cb => cb(payload));
  }

  addOpenChatRequestListener(cb: (payload: OpenChatRequestPayload) => void): void {
    if (this.openChatRequestListeners.indexOf(cb) < 0) {
      this.openChatRequestListeners.push(cb);
    }
  }

  removeOpenChatRequestListener(cb: (payload: OpenChatRequestPayload) => void): void {
    const i = this.openChatRequestListeners.indexOf(cb);
    if (i >= 0) {
      this.openChatRequestListeners.splice(i, 1);
    }
  }

  emitOpenChatRequest(payload: OpenChatRequestPayload): void {
    this.openChatRequestListeners.forEach(v => v(payload));
  }

  addOpenGroupInfoRequestListener(cb: (payload: OpenGroupInfoRequestPayload) => void): void {
    if (this.openGroupInfoRequestListeners.indexOf(cb) < 0) {
      this.openGroupInfoRequestListeners.push(cb);
    }
  }

  removeOpenGroupInfoRequestListener(cb: (payload: OpenGroupInfoRequestPayload) => void): void {
    const i = this.openGroupInfoRequestListeners.indexOf(cb);
    if (i >= 0) {
      this.openGroupInfoRequestListeners.splice(i, 1);
    }
  }

  emitOpenGroupInfoRequest(payload: OpenGroupInfoRequestPayload): void {
    this.openGroupInfoRequestListeners.forEach(v => v(payload));
  }
}

export const GlobalStateManager = new GlobalStateManagerImpl();
