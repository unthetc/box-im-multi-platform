
import { MessageType } from '../constants/MessageConstants';
import { GlobalStateManager, type FriendOnlineStatusPayload, type RtcMessagePayload } from './GlobalStateManager';
import { appendSystemMessage } from './SystemMessageStore';
import { chatRepository } from '../../../feature/chat/data/repository/ChatRepositoryImpl';
import { TokenManager } from '../manager/TokenManager';

export type WsDataPayload = Record<string, Object | number | string | boolean | null | undefined>;

export interface FlushHandlers {
  onPrivate: (payload: WsDataPayload) => void;
  onGroup: (payload: WsDataPayload) => void;
  onSystem: (payload: WsDataPayload) => void;
}

function isRtcPrivateType(t: number): boolean {
  return t === MessageType.RTC_SETUP_VOICE || t === MessageType.RTC_SETUP_VIDEO ||
    t === MessageType.RTC_ACCEPT || t === MessageType.RTC_REJECT || t === MessageType.RTC_CANCEL ||
    t === MessageType.RTC_FAILED ||
    t === MessageType.RTC_HANDUP || t === MessageType.RTC_OFFER || t === MessageType.RTC_ANSWER || t === MessageType.RTC_CANDIDATE;
}

function isRtcGroupType(t: number): boolean {
  return t >= 200 && t <= 212;
}

function isFriendStatusType(t: number): boolean {
  return t === MessageType.FRIEND_ONLINE || t === MessageType.FRIEND_DND || t === MessageType.FRIEND_TOP || t === MessageType.FRIEND_NEW || t === MessageType.FRIEND_DEL;
}

function isFriendRequestType(t: number): boolean {
  return t === MessageType.FRIEND_REQ_APPLY || t === MessageType.FRIEND_REQ_APPROVE || t === MessageType.FRIEND_REQ_REJECT || t === MessageType.FRIEND_REQ_RECALL;
}

function isGroupStatusType(t: number): boolean {
  return t === MessageType.GROUP_NEW || t === MessageType.GROUP_DEL || t === MessageType.GROUP_TOP ||
    t === MessageType.GROUP_DND || t === MessageType.GROUP_ALL_MUTED || t === MessageType.GROUP_MEMBER_MUTED || t === MessageType.RTC_GROUP_INFO;
}

export interface IMessageHandler {
  setBuffering(value: boolean): void;
  clearBuffers(): void;
  isBuffering(): boolean;
  registerFlushHandlers(handlers: FlushHandlers): void;
  bufferPrivateMessage(payload: WsDataPayload): void;
  bufferGroupMessage(payload: WsDataPayload): void;
  bufferSystemMessage(payload: WsDataPayload): void;
  flushBufferedMessages(): void;
  handlePrivateMessage(payload: WsDataPayload): void;
  handleGroupMessage(payload: WsDataPayload): void;
  handleSystemMessage(payload: WsDataPayload): void;
}

interface IOnlineContent {
  userId?: number;
  terminal?: number;
  online?: boolean;
}

function safeStr(v: Object | null | undefined): string | undefined {
  if (v == null) return undefined;
  if (typeof v === 'string') return v;
  if (typeof v === 'number' || typeof v === 'boolean') return String(v);
  return undefined;
}

function buildRtcPayload(payload: WsDataPayload): RtcMessagePayload {
  const p: RtcMessagePayload = {
    type: (payload['type'] as number) ?? 0,
    sendId: (payload['sendId'] as number) ?? 0
  };
  const recvId = payload['recvId'] as number | undefined;
  if (recvId !== undefined) p.recvId = recvId;
  const content = safeStr(payload['content']);
  if (content !== undefined) p.content = content;
  const sendNickName = safeStr(payload['sendNickName'] ?? payload['sendName']);
  if (sendNickName !== undefined) p.sendNickName = sendNickName;
  const headImage = safeStr(payload['headImage'] ?? payload['sendHeadImage']);
  if (headImage !== undefined) p.headImage = headImage;
  const selfSend = payload['selfSend'] as boolean | undefined;
  if (selfSend !== undefined) p.selfSend = selfSend;
  return p;
}

function buildRtcPayloadGroup(payload: WsDataPayload): RtcMessagePayload {
  const p: RtcMessagePayload = {
    type: (payload['type'] as number) ?? 0,
    sendId: (payload['sendId'] as number) ?? 0
  };
  const groupId = payload['groupId'] as number | undefined;
  if (groupId !== undefined) p.groupId = groupId;
  const content = safeStr(payload['content']);
  if (content !== undefined) p.content = content;
  const sendNickName = safeStr(payload['sendNickName'] ?? payload['sendName']);
  if (sendNickName !== undefined) p.sendNickName = sendNickName;
  const headImage = payload['headImage'] as string | null | undefined;
  if (headImage !== undefined) p.headImage = headImage;
  const selfSend = payload['selfSend'] as boolean | undefined;
  if (selfSend !== undefined) p.selfSend = selfSend;
  return p;
}

class MessageHandlerImpl implements IMessageHandler {
  private buffering: boolean = false;
  private privateBuffer: WsDataPayload[] = [];
  private groupBuffer: WsDataPayload[] = [];
  private systemBuffer: WsDataPayload[] = [];
  private flushHandlers: FlushHandlers | null = null;

  setBuffering(value: boolean): void {
    this.buffering = value;
  }

  clearBuffers(): void {
    this.privateBuffer = [];
    this.groupBuffer = [];
    this.systemBuffer = [];
  }

  isBuffering(): boolean {
    return this.buffering;
  }

  registerFlushHandlers(handlers: FlushHandlers): void {
    this.flushHandlers = handlers;
  }

  bufferPrivateMessage(payload: WsDataPayload): void {
    this.privateBuffer.push(payload);
  }

  bufferGroupMessage(payload: WsDataPayload): void {
    this.groupBuffer.push(payload);
  }

  bufferSystemMessage(payload: WsDataPayload): void {
    this.systemBuffer.push(payload);
  }

  flushBufferedMessages(): void {
    const h = this.flushHandlers;
    if (!h) {
      this.clearBuffers();
      return;
    }
    const pb = this.privateBuffer;
    const gb = this.groupBuffer;
    const sb = this.systemBuffer;
    this.privateBuffer = [];
    this.groupBuffer = [];
    this.systemBuffer = [];
    for (let i = 0; i < pb.length; i++) {
      h.onPrivate(pb[i]);
    }
    for (let j = 0; j < gb.length; j++) {
      h.onGroup(gb[j]);
    }
    for (let k = 0; k < sb.length; k++) {
      h.onSystem(sb[k]);
    }
  }

  handlePrivateMessage(payload: WsDataPayload): void {
    const t = (payload['type'] as number) ?? 0;
    if (isRtcPrivateType(t)) {
      GlobalStateManager.emitRtcMessage(buildRtcPayload(payload));
      return;
    }
    
    if (isFriendRequestType(t)) {
      
      void GlobalStateManager.refreshFriendRequestBadgeFromServer();
      return;
    }
    if (isFriendStatusType(t)) {
      if (t === MessageType.FRIEND_ONLINE) {
        const rawContent = (payload['content'] as string) ?? '';
        try {
          if (rawContent.length > 0) {
            const parsed: IOnlineContent = JSON.parse(rawContent) as IOnlineContent;
            const uid = parsed.userId ?? 0;
            const online = parsed.online === true;
            if (uid > 0) {
              const p: FriendOnlineStatusPayload = { userId: uid, online: online };
              GlobalStateManager.emitFriendOnlineStatus(p);
            }
            GlobalStateManager.notifyRefreshFriends();
            GlobalStateManager.notifyRefreshChats();
          } else {
            GlobalStateManager.notifyRefreshFriends();
          }
        } catch (_) {
          GlobalStateManager.notifyRefreshFriends();
        }
        return;
      }
      
      GlobalStateManager.notifyRefreshFriends();
      GlobalStateManager.notifyRefreshChats();
      return;
    }
    if (t === MessageType.READED) {
      const currentUserId = TokenManager.getUserId();
      const sendId = (payload['sendId'] as number) ?? 0;
      const recvId = (payload['recvId'] as number) ?? 0;
      
      const friendId = (sendId !== 0 && sendId !== currentUserId) ? sendId : ((recvId !== 0 && recvId !== currentUserId) ? recvId : 0);
      if (friendId > 0 && chatRepository.applyReadedFromWs) {
        void chatRepository.applyReadedFromWs(`private_${friendId}`, false);
      }
      return;
    }
    if (t === MessageType.RECEIPT) {
      const currentUserId = TokenManager.getUserId();
      const sendId = (payload['sendId'] as number) ?? 0;
      const recvId = (payload['recvId'] as number) ?? 0;
      const friendId = (sendId !== 0 && sendId !== currentUserId) ? sendId : ((recvId !== 0 && recvId !== currentUserId) ? recvId : 0);
      const raw = (payload['content'] as string) ?? '';
      const maxId = raw.length > 0 ? (Number(raw) || 0) : 0;
      if (friendId > 0 && chatRepository.applyPrivateReceiptFromWs) {
        void chatRepository.applyPrivateReceiptFromWs(`private_${friendId}`, maxId > 0 ? maxId : undefined);
      }
      return;
    }
    if (t === MessageType.RECALL) {
      const raw = (payload['content'] as string) ?? '';
      const recalledId = Number(raw) || 0;
      const currentUserId = TokenManager.getUserId();
      const selfSend = (payload['sendId'] as number) === currentUserId;
      const friendId = selfSend ? ((payload['recvId'] as number) ?? 0) : ((payload['sendId'] as number) ?? 0);
      const chatId = `private_${friendId}`;
      const sendTime = (payload['sendTime'] as number) ?? Date.now();
      if (recalledId > 0 && chatRepository.applyRecallFromWs) {
        void chatRepository.applyRecallFromWs(chatId, recalledId, (payload['sendId'] as number) ?? 0, (payload['sendNickName'] as string) ?? null, sendTime);
      }
      return;
    }
  }

  handleGroupMessage(payload: WsDataPayload): void {
    const t = (payload['type'] as number) ?? 0;
    if (isRtcGroupType(t)) {
      GlobalStateManager.emitRtcMessage(buildRtcPayloadGroup(payload));
      return;
    }
    if (isGroupStatusType(t)) {
      GlobalStateManager.notifyRefreshGroups();
    }
    if (t === MessageType.READED) {
      const groupId = (payload['groupId'] as number) ?? 0;
      if (groupId > 0 && chatRepository.applyReadedFromWs) {
        void chatRepository.applyReadedFromWs(`group_${groupId}`, true);
      }
      return;
    }
    if (t === MessageType.RECALL) {
      const raw = (payload['content'] as string) ?? '';
      const recalledId = Number(raw) || 0;
      const groupId = (payload['groupId'] as number) ?? 0;
      const chatId = `group_${groupId}`;
      const sendTime = (payload['sendTime'] as number) ?? Date.now();
      if (recalledId > 0 && groupId > 0 && chatRepository.applyRecallFromWs) {
        void chatRepository.applyRecallFromWs(chatId, recalledId, (payload['sendId'] as number) ?? 0, (payload['sendNickName'] as string) ?? null, sendTime);
      }
      return;
    }
    if (t === MessageType.RECEIPT) {
      const groupId = (payload['groupId'] as number) ?? 0;
      const chatId = `group_${groupId}`;
      const msgId = (payload['id'] as number) ?? 0;
      const rcRaw = payload['readedCount'] ?? payload['readCount'];
      let readedCount = 0;
      if (typeof rcRaw === 'number' && !Number.isNaN(rcRaw)) {
        readedCount = rcRaw;
      } else if (rcRaw != null) {
        const p = parseInt(String(rcRaw), 10);
        readedCount = Number.isNaN(p) ? 0 : p;
      }
      const ro = payload['receiptOk'];
      const receiptOk = ro === true || ro === 1 || ro === '1' || ro === 'true';
      if (groupId > 0 && msgId > 0 && chatRepository.applyReceiptFromWs) {
        void chatRepository.applyReceiptFromWs(chatId, msgId, readedCount, receiptOk);
      }
      return;
    }
  }

  
  handleSystemMessage(payload: WsDataPayload): void {
    const id = (payload['id'] as number) ?? Date.now();
    const rawContent = (payload['content'] as string) ?? '';
    let title = '';
    let body = rawContent;
    if (rawContent.length > 0) {
      try {
        const o = JSON.parse(rawContent) as Record<string, string>;
        title = (o['title'] as string) ?? '';
        body = (o['content'] as string) ?? rawContent;
      } catch (_) {
        body = rawContent;
      }
    }
    const sendTime = (payload['sendTime'] as number) ?? Date.now();
    appendSystemMessage({
      id: id,
      title: title,
      body: body,
      sendTime: sendTime,
      rawContent: rawContent
    });
    GlobalStateManager.notifyRefreshChats();
  }
}

export const MessageHandler: IMessageHandler = new MessageHandlerImpl();
