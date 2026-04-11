
import webSocket from '@ohos.net.webSocket';
import { AppConfig } from '../../common/config/AppConfig';
import { AppStateManager } from '../../common/state/AppStateManager';
import { MessageHandler, type WsDataPayload } from '../../common/state/MessageHandler';
import { GlobalStateManager } from '../../common/state/GlobalStateManager';
import type { Message, QuoteMessageRef } from '../../domain/model/Message';
import type { Chat } from '../../domain/model/Chat';
import { ChatType } from '../../domain/model/Chat';
import type { NewChatMessagePayload } from '../../common/state/GlobalStateManager';
import { MessageType, isNormalMessage } from '../../common/constants/MessageConstants';
import { TokenManager } from '../../common/manager/TokenManager';
import { WS_RECONNECT_DELAY_MS } from '../../common/constants/ChatPagingConstants';
import { log } from '../../common/util/Logger';

export const WS_CMD_LOGIN = 0;
export const WS_CMD_HEARTBEAT = 1;
export const WS_CMD_FORCE_LOGOUT = 2;
export const WS_CMD_PRIVATE_MSG = 3;
export const WS_CMD_GROUP_MSG = 4;
export const WS_CMD_SYSTEM_MSG = 5;

const HEARTBEAT_INTERVAL_MS = 20000;

interface WsMessage {
  cmd?: number;
  data?: Record<string, object | number | string | boolean | null | undefined>;
}

interface IWsInstance {
  connect(url: string, options: object, callback: (err: Error) => void): void;
  send(data: string): void;
  close(): void;
  on(type: string, callback: (err: Error, value: string | object) => void): void;
}


interface IWsLoginData {
  accessToken: string;
  devId?: number;
}

interface IWsSendPayload {
  cmd: number;
  data?: IWsLoginData | Record<string, number>;
}

interface IConnectOptions {
  
}

let wsInstance: IWsInstance | null = null;
let heartbeatTimer: number | null = null;
let wsConnected: boolean = false;

let wsPendingConnect: boolean = false;

let wsLastReceivedAt: number = 0;

function clearHeartbeat(): void {
  if (heartbeatTimer != null) {
    clearInterval(heartbeatTimer);
    heartbeatTimer = null;
  }
}

function startHeartbeat(sendFn: () => void): void {
  clearHeartbeat();
  heartbeatTimer = setInterval(() => {
    if (wsConnected) {
      sendFn();
      
      const now = Date.now();
      if (wsLastReceivedAt > 0 && (now - wsLastReceivedAt) > (HEARTBEAT_INTERVAL_MS * 3)) {
        try {
          wsInstance?.close();
        } catch (_e) {
        }
      }
    }
  }, HEARTBEAT_INTERVAL_MS) as number;
}

function parseQuoteFromWsData(data: Record<string, object | number | string | boolean | null | undefined>): QuoteMessageRef | undefined {
  const raw = data['quoteMessage'] as Record<string, object | number | string | boolean | null | undefined> | null | undefined;
  if (raw == null || typeof raw !== 'object') {
    return undefined;
  }
  const id = raw['id'] as number;
  if (typeof id !== 'number' || id <= 0) {
    return undefined;
  }
  const ref: QuoteMessageRef = {
    id: id,
    sendId: (raw['sendId'] as number) ?? 0,
    sendNickName: (raw['sendNickName'] as string) ?? null,
    content: (raw['content'] as string) ?? '',
    type: (raw['type'] as number) ?? 0,
    status: (raw['status'] as number) ?? 0
  };
  return ref;
}

function parseAtUserIdsFromWsData(data: Record<string, object | number | string | boolean | null | undefined>): number[] | null {
  const raw = data['atUserIds'] as number[] | null | undefined;
  if (raw == null || !Array.isArray(raw)) {
    return null;
  }
  return raw;
}

function buildMessageFromPayload(data: Record<string, object | number | string | boolean | null | undefined>,
  chatId: string, selfSend: boolean): Message {
  const qid = data['quoteMessageId'] as number | null | undefined;
  const quoteMessageId = qid != null && qid > 0 ? qid : undefined;
  const quoteMessage = parseQuoteFromWsData(data);
  const atUserIds = parseAtUserIdsFromWsData(data);
  const msg: Message = {
    id: (data['id'] as number) ?? 0,
    chatId: chatId,
    sendId: (data['sendId'] as number) ?? 0,
    recvId: (data['recvId'] as number) ?? undefined,
    groupId: (data['groupId'] as number) ?? undefined,
    type: (data['type'] as number) ?? MessageType.TEXT,
    content: (data['content'] as string) ?? '',
    sendTime: (data['sendTime'] as number) ?? 0,
    status: (data['status'] as number) ?? 0,
    selfSend: selfSend,
    senderName: (data['sendNickName'] as string) ?? null,
    senderAvatar: (data['sendHeadImage'] as string) ?? null
  };
  if (quoteMessageId != null) {
    msg.quoteMessageId = quoteMessageId;
  }
  if (quoteMessage != null) {
    msg.quoteMessage = quoteMessage;
  }
  if (atUserIds != null) {
    msg.atUserIds = atUserIds;
  }
  const rcpt = data['receipt'] as boolean | undefined;
  if (rcpt === true) {
    msg.receipt = true;
  }
  return msg;
}

function buildChatFromPayload(data: Record<string, object | number | string | boolean | null | undefined>,
  chatId: string, isGroup: boolean): Chat {
  const targetId = isGroup ? ((data['groupId'] as number) ?? 0) : ((data['sendId'] as number) ?? 0);
  const chat: Chat = {
    id: chatId,
    type: isGroup ? ChatType.GROUP : ChatType.PRIVATE,
    targetId: targetId,
    showName: (data['sendNickName'] as string) ?? '',
    headImage: (data['sendHeadImage'] as string) ?? null,
    lastContent: (data['content'] as string) ?? null,
    lastSendTime: (data['sendTime'] as number) ?? 0,
    unreadCount: 0,
    isDnd: false,
    isTop: false,
    atMe: false,
    atAll: false
  };
  return chat;
}

function handlePrivateMessageData(data: Record<string, object | number | string | boolean | null | undefined>,
  currentUserId: number): void {
  MessageHandler.handlePrivateMessage(data as WsDataPayload);
  const type = (data['type'] as number) ?? 0;
  if (isNormalMessage(type as MessageType)) {
    const selfSend = (data['sendId'] as number) === currentUserId;
    const friendId = selfSend ? (data['recvId'] as number) : (data['sendId'] as number);
    const chatId = `private_${friendId ?? 0}`;
    const message = buildMessageFromPayload(data, chatId, selfSend);
    const chat = buildChatFromPayload(data, chatId, false);
    const payload: NewChatMessagePayload = { chatId: chatId, message: message, chat: chat };
    GlobalStateManager.emitNewChatMessage(payload);
    log('WS', `private msg type=${type} chatId=${chatId} msgId=${message.id} selfSend=${selfSend}`);
  }
}

function handleGroupMessageData(data: Record<string, object | number | string | boolean | null | undefined>,
  currentUserId: number): void {
  MessageHandler.handleGroupMessage(data as WsDataPayload);
  const type = (data['type'] as number) ?? 0;
  if (isNormalMessage(type as MessageType)) {
    const groupId = (data['groupId'] as number) ?? 0;
    const chatId = `group_${groupId}`;
    const selfSend = (data['sendId'] as number) === currentUserId;
    const message = buildMessageFromPayload(data, chatId, selfSend);
    const chat = buildChatFromPayload(data, chatId, true);
    const payload: NewChatMessagePayload = { chatId: chatId, message: message, chat: chat };
    GlobalStateManager.emitNewChatMessage(payload);
    log('WS', `group msg type=${type} chatId=${chatId} msgId=${message.id} selfSend=${selfSend}`);
  }
}

function getCurrentUserId(): number {
  return TokenManager.getUserId();
}

function handleMessage(text: string, onForceLogout: () => void): void {
  let parsed: WsMessage;
  try {
    parsed = JSON.parse(text) as WsMessage;
  } catch {
    return;
  }
  const cmd = parsed.cmd ?? -1;
  const data = parsed.data ?? ({} as Record<string, object | number | string | boolean | null | undefined>);
  const currentUserId = getCurrentUserId();

  if (cmd === WS_CMD_LOGIN) {
    AppStateManager.onWebSocketConnected();
    return;
  }
  if (cmd === WS_CMD_HEARTBEAT) return;
  if (cmd === WS_CMD_FORCE_LOGOUT) {
    onForceLogout();
    return;
  }
  if (cmd === WS_CMD_PRIVATE_MSG) {
    if (MessageHandler.isBuffering()) {
      MessageHandler.bufferPrivateMessage(data);
    } else {
      handlePrivateMessageData(data, currentUserId);
    }
    return;
  }
  if (cmd === WS_CMD_GROUP_MSG) {
    if (MessageHandler.isBuffering()) {
      MessageHandler.bufferGroupMessage(data);
    } else {
      handleGroupMessageData(data, currentUserId);
    }
    return;
  }
  if (cmd === WS_CMD_SYSTEM_MSG) {
    if (MessageHandler.isBuffering()) {
      MessageHandler.bufferSystemMessage(data);
    } else {
      MessageHandler.handleSystemMessage(data as WsDataPayload);
    }
  }
}

class WebSocketManagerImpl {
  private url: string = '';
  private accessToken: string = '';
  private sendHeartbeatFn: () => void = () => {};
  private manualDisconnect: boolean = false;
  private reconnectTimerId: number = -1;
  private sessionDevId: number = Math.floor(Math.random() * 1000000);
  
  private connectSeq: number = 0;
  
  private reconnectAttempt: number = 0;

  private clearReconnectTimer(): void {
    if (this.reconnectTimerId >= 0) {
      clearTimeout(this.reconnectTimerId);
      this.reconnectTimerId = -1;
    }
  }

  private scheduleReconnect(): void {
    if (this.manualDisconnect) {
      return;
    }
    if (this.accessToken.length === 0 || !TokenManager.isLoggedIn()) {
      return;
    }
    if (this.reconnectTimerId >= 0) {
      return;
    }
    const token = this.accessToken;
    
    const base = WS_RECONNECT_DELAY_MS;
    const cap = 60000;
    const exp = Math.min(6, Math.max(0, this.reconnectAttempt));
    const backoff = Math.min(cap, base * Math.pow(2, exp));
    const jitter = Math.floor(Math.random() * 500);
    const delay = Math.max(1000, backoff + jitter);
    this.reconnectTimerId = setTimeout(() => {
      this.reconnectTimerId = -1;
      if (!this.manualDisconnect && TokenManager.isLoggedIn() && token.length > 0) {
        this.connect(token);
      }
    }, delay) as number;
  }

  connect(accessToken: string): void {
    
    if (accessToken.length > 0 && accessToken === this.accessToken && (wsConnected || wsPendingConnect) && wsInstance != null) {
      return;
    }
    this.manualDisconnect = false;
    this.clearReconnectTimer();
    AppStateManager.setInitialized(false);
    MessageHandler.clearBuffers();
    this.accessToken = accessToken;
    
    this.url = `${AppConfig.WS_URL}`;
    log('WS', `connect start url=${this.url} tokenLen=${accessToken.length}`);
    wsPendingConnect = true;
    this.connectSeq++;
    const seq = this.connectSeq;
    try {
      if (wsInstance != null) {
        wsInstance.close();
        wsInstance = null;
      }
      wsConnected = false;
      wsLastReceivedAt = 0;
      wsInstance = webSocket.createWebSocket() as IWsInstance;
      const self = this;
      this.sendHeartbeatFn = (): void => {
        const payload: IWsSendPayload = { cmd: WS_CMD_HEARTBEAT };
        self.sendPayload(payload);
      };
      wsInstance.on('open', () => {
        if (seq !== self.connectSeq) return;
        wsPendingConnect = false;
        wsConnected = true;
        wsLastReceivedAt = Date.now();
        self.reconnectAttempt = 0;
        log('WS', 'socket open -> send login');
        const loginData: IWsLoginData = { accessToken: this.accessToken, devId: this.sessionDevId };
        const loginPayload: IWsSendPayload = { cmd: WS_CMD_LOGIN, data: loginData };
        this.sendPayload(loginPayload);
        startHeartbeat(this.sendHeartbeatFn);
      });
      wsInstance.on('message', (err: Error, value: string | object) => {
        if (seq !== self.connectSeq) return;
        const text = typeof value === 'string' ? value : '';
        if (text.length > 0) {
          wsLastReceivedAt = Date.now();
          try {
            const peek = JSON.parse(text) as WsMessage;
            const cmd = (peek.cmd as number) ?? -1;
            
            if (cmd !== WS_CMD_HEARTBEAT) {
              log('WS', `recv cmd=${cmd}`);
            }
          } catch {
          }
          handleMessage(text, () => { this.disconnect(); });
        }
      });
      wsInstance.on('close', () => {
        if (seq !== self.connectSeq) return;
        wsPendingConnect = false;
        clearHeartbeat();
        wsConnected = false;
        wsInstance = null;
        log('WS', 'socket close -> reconnect');
        self.reconnectAttempt++;
        self.scheduleReconnect();
      });
      wsInstance.on('error', () => {
        if (seq !== self.connectSeq) return;
        wsPendingConnect = false;
        clearHeartbeat();
        wsConnected = false;
        wsInstance = null;
        log('WS', 'socket error -> reconnect');
        self.reconnectAttempt++;
        self.scheduleReconnect();
      });
      const connectOptions: IConnectOptions = {};
      wsInstance.connect(this.url, connectOptions, (err: Error) => {
        if (seq !== self.connectSeq) return;
        if (err) {
          wsPendingConnect = false;
          wsConnected = false;
          wsInstance = null;
          log('WS', `connect callback err=${err.message ?? ''}`);
          self.reconnectAttempt++;
          self.scheduleReconnect();
        }
      });
    } catch (_) {
      wsPendingConnect = false;
      wsInstance = null;
      log('WS', 'connect exception');
      this.reconnectAttempt++;
    }
  }

  private sendPayload(data: IWsSendPayload): void {
    if (wsInstance != null && wsConnected) {
      wsInstance.send(JSON.stringify(data));
    }
  }

  disconnect(): void {
    wsPendingConnect = false;
    this.manualDisconnect = true;
    this.clearReconnectTimer();
    clearHeartbeat();
    
    this.connectSeq++;
    if (wsInstance != null) {
      wsInstance.close();
      wsInstance = null;
    }
    wsConnected = false;
    wsLastReceivedAt = 0;
    this.accessToken = '';
    this.reconnectAttempt = 0;
  }

  send(data: object): void {
    if (wsInstance != null && wsConnected) {
      wsInstance.send(JSON.stringify(data));
    }
  }

  isConnected(): boolean {
    return wsInstance != null && wsConnected;
  }

  
  isSocketConnecting(): boolean {
    return wsPendingConnect || (wsInstance != null && !wsConnected);
  }
}

export const WebSocketManager = new WebSocketManagerImpl();

MessageHandler.registerFlushHandlers({
  onPrivate: (payload: WsDataPayload) => {
    handlePrivateMessageData(payload as Record<string, object | number | string | boolean | null | undefined>,
      getCurrentUserId());
  },
  onGroup: (payload: WsDataPayload) => {
    handleGroupMessageData(payload as Record<string, object | number | string | boolean | null | undefined>,
      getCurrentUserId());
  },
  onSystem: (payload: WsDataPayload) => {
    MessageHandler.handleSystemMessage(payload);
  }
});
