
import { ChatType } from '../../../../core/domain/model/Chat';
import type { Chat } from '../../../../core/domain/model/Chat';
import type { Message, QuoteMessageRef } from '../../../../core/domain/model/Message';
import type { ChatRepository, ChatMessageSearchResult, SendMessageOptions } from '../../../../core/domain/repository/ChatRepository';
import { TokenManager } from '../../../../core/common/manager/TokenManager';
import { GlobalStateManager, type NewChatMessagePayload } from '../../../../core/common/state/GlobalStateManager';
import { MessageType, MessageStatus, getContentPreview } from '../../../../core/common/constants/MessageConstants';
import { isApiSuccess } from '../../../../core/network/model/ApiResponse';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';
import {
  sendPrivateMessageApi,
  sendGroupMessageApi,
  markPrivateAsReadApi,
  markGroupAsReadApi,
  recallPrivateMessageApi,
  recallGroupMessageApi,
  loadPrivateOfflineMessagesApi,
  loadGroupOfflineMessagesApi,
  type OfflineMessageItem,
  type MessageRequest,
  type QuoteMessageInfo
} from '../api/MessageApi';
import { uploadBinaryFileApi, uploadImageFileApi, uploadVideoFileApi } from '../api/FileApi';
import { BoxImDatabase, type MessageGlobalTextSearchResult, type MessageSearchHitEntity } from '../../../../core/database/BoxImDatabase';
import { AppStateManager } from '../../../../core/common/state/AppStateManager';
import { setFriendTopApi, setFriendDndApi } from '../../../friend/data/api/FriendApi';
import { setGroupTopApi, setGroupDndApi } from '../../../group/data/api/GroupApi';
import { CHAT_MESSAGE_PAGE_SIZE } from '../../../../core/common/constants/ChatPagingConstants';
import { log } from '../../../../core/common/util/Logger';
import { saveChatDraft } from '../../../../core/common/store/ChatDraftStore';

const chatsMap: Map<string, Chat> = new Map();
const messagesMap: Map<string, Message[]> = new Map();
const messageListenersMap: Map<string, Set<() => void>> = new Map();
let dbInited = false;
let activeChatId: string = '';
let bulkSyncDepth: number = 0;
let unreadDbSyncListenerAdded: boolean = false;
let lastUnreadBumpMs: number = 0;

function pad2(n: number): string {
  return n < 10 ? '0' + n : '' + n;
}


function formatTimeTip(sendTime: number): string {
  const d = new Date(sendTime);
  const now = new Date();
  const sameDay = d.getFullYear() === now.getFullYear() && d.getMonth() === now.getMonth() && d.getDate() === now.getDate();
  if (sameDay) {
    return `${pad2(d.getHours())}:${pad2(d.getMinutes())}`;
  }
  const yesterday = new Date(now);
  yesterday.setDate(yesterday.getDate() - 1);
  if (d.getFullYear() === yesterday.getFullYear() && d.getMonth() === yesterday.getMonth() && d.getDate() === yesterday.getDate()) {
    return `昨天 ${pad2(d.getHours())}:${pad2(d.getMinutes())}`;
  }
  return `${d.getMonth() + 1}月${d.getDate()}日 ${pad2(d.getHours())}:${pad2(d.getMinutes())}`;
}

function getOwnerId(): number {
  return TokenManager.getUserId();
}

async function ensureDb(): Promise<void> {
  if (!dbInited) {
    await BoxImDatabase.init();
    dbInited = true;
  }
}

function notifyMessageListeners(chatId: string): void {
  const set = messageListenersMap.get(chatId);
  if (set) {
    set.forEach(cb => cb());
  }
}

interface ChatOverrides {
  showName?: string;
  headImage?: string | null;
  lastContent?: string | null;
  lastSendTime?: number;
  unreadCount?: number;
  isDnd?: boolean;
  isTop?: boolean;
  atMe?: boolean;
  atAll?: boolean;
  localClearedAt?: number;
}

function copyChatWith(chat: Chat, overrides: ChatOverrides): Chat {
  return {
    id: chat.id,
    type: chat.type,
    targetId: chat.targetId,
    showName: overrides.showName !== undefined ? overrides.showName : chat.showName,
    headImage: overrides.headImage !== undefined ? overrides.headImage : chat.headImage,
    lastContent: overrides.lastContent !== undefined ? overrides.lastContent : chat.lastContent,
    lastSendTime: overrides.lastSendTime !== undefined ? overrides.lastSendTime : chat.lastSendTime,
    unreadCount: overrides.unreadCount !== undefined ? overrides.unreadCount : chat.unreadCount,
    isDnd: overrides.isDnd !== undefined ? overrides.isDnd : chat.isDnd,
    isTop: overrides.isTop !== undefined ? overrides.isTop : chat.isTop,
    atMe: overrides.atMe !== undefined ? overrides.atMe : chat.atMe,
    atAll: overrides.atAll !== undefined ? overrides.atAll : chat.atAll,
    localClearedAt: overrides.localClearedAt !== undefined ? overrides.localClearedAt : (chat.localClearedAt ?? 0)
  };
}


function replaceChatsMapFromDaoRows(rows: Chat[]): void {
  chatsMap.clear();
  for (let i = 0; i < rows.length; i++) {
    chatsMap.set(rows[i].id, rows[i]);
  }
}

async function refreshChatsMapFromDao(): Promise<void> {
  await ensureDb();
  const ownerId = getOwnerId();
  if (ownerId <= 0) {
    return;
  }
  const rows = await BoxImDatabase.chatDao.queryAll(ownerId);
  replaceChatsMapFromDaoRows(rows);
}


async function recomputeTotalUnreadFromDb(): Promise<void> {
  await ensureDb();
  const ownerId = getOwnerId();
  if (ownerId <= 0) {
    return;
  }
  const sum = await BoxImDatabase.chatDao.getTotalUnreadSum(ownerId);
  log('Unread', `recomputeTotalUnreadFromDb ownerId=${ownerId} sum=${sum}`);
  
  const current = GlobalStateManager.getTotalUnreadCount();
  const now = Date.now();
  if (sum < current && now - lastUnreadBumpMs < 800) {
    log('Unread', `skipStaleDbSum sum=${sum} current=${current} ageMs=${now - lastUnreadBumpMs}`);
    return;
  }
  GlobalStateManager.setTotalUnreadCount(sum);
}


function recomputeTotalUnreadFromChatsMap(): void {
  let sum = 0;
  chatsMap.forEach((c: Chat) => {
    sum += c.unreadCount;
  });
  GlobalStateManager.setTotalUnreadCount(sum);
}

function updateChatLastMessage(chatId: string, lastContent: string, lastSendTime: number): void {
  const chat = chatsMap.get(chatId);
  if (chat) {
    
    const updated = copyChatWith(chat, { lastContent: lastContent, lastSendTime: lastSendTime, localClearedAt: 0 });
    chatsMap.set(chatId, updated);
  }
  if (bulkSyncDepth <= 0) {
    GlobalStateManager.notifyRefreshChats();
  }
}

function beginBulkSync(): void {
  bulkSyncDepth++;
}

function endBulkSync(): void {
  bulkSyncDepth = Math.max(0, bulkSyncDepth - 1);
  if (bulkSyncDepth === 0) {
    void recomputeTotalUnreadFromDb();
    GlobalStateManager.notifyRefreshChats();
  }
}

function findMessageByTmpId(list: Message[], tmpId: string): Message | undefined {
  return list.find(m => m.tmpId === tmpId);
}

function mapQuoteInfo(q: QuoteMessageInfo): QuoteMessageRef {
  return {
    id: q.id,
    sendId: q.sendId,
    sendNickName: q.sendNickName ?? null,
    content: q.content ?? '',
    type: q.type,
    status: 0
  };
}

class ChatRepositoryImpl implements ChatRepository {
  setActiveChatId(chatId: string | null): void {
    activeChatId = chatId ?? '';
  }

  getActiveChatId(): string {
    return activeChatId;
  }

  async getChats(): Promise<Chat[]> {
    await ensureDb();
    const ownerId = getOwnerId();
    if (bulkSyncDepth <= 0) {
      log('Chat', `getChats ownerId=${ownerId}`);
    }
    let fromDb = await BoxImDatabase.chatDao.queryAll(ownerId);
    
    if (fromDb.length === 0) {
      const snaps = await BoxImDatabase.messageDao.queryChatLatestSnapshots(ownerId, 500);
      for (let i = 0; i < snaps.length; i++) {
        const s = snaps[i];
        const id = s.chatId;
        let type: ChatType = ChatType.PRIVATE;
        let targetId = 0;
        if (id.startsWith('group_')) {
          type = ChatType.GROUP;
          targetId = Number(id.slice('group_'.length)) || 0;
        } else if (id.startsWith('private_')) {
          type = ChatType.PRIVATE;
          targetId = Number(id.slice('private_'.length)) || 0;
        } else {
          type = ChatType.SYSTEM;
          targetId = 0;
        }
        const chat: Chat = {
          id: id,
          type: type,
          targetId: targetId,
          showName: '',
          headImage: null,
          lastContent: getContentPreview(s.type, s.content),
          lastSendTime: s.sendTime,
          unreadCount: 0,
          isDnd: false,
          isTop: false,
          atMe: false,
          atAll: false
        };
        await BoxImDatabase.chatDao.insertOrReplace(chat, ownerId);
      }
      fromDb = await BoxImDatabase.chatDao.queryAll(ownerId);
    }
    replaceChatsMapFromDaoRows(fromDb);
    const list = Array.from(chatsMap.values());
    list.sort((a, b) => {
      if (a.isTop !== b.isTop) {
        return a.isTop ? -1 : 1;
      }
      return b.lastSendTime - a.lastSendTime;
    });
    return list;
  }

  async getChat(chatId: string): Promise<Chat | null> {
    await ensureDb();
    const ownerId = getOwnerId();
    const fromDb = await BoxImDatabase.chatDao.queryAll(ownerId);
    replaceChatsMapFromDaoRows(fromDb);
    return chatsMap.get(chatId) ?? null;
  }

  refreshChats(): Promise<void> {
    GlobalStateManager.notifyRefreshChats();
    return Promise.resolve(undefined);
  }

  async getMessages(chatId: string): Promise<Message[]> {
    await ensureDb();
    const ownerId = getOwnerId();
    
    
    const mem = messagesMap.get(chatId) ?? [];
    const initialLimit = 200;
    const fromDb = await BoxImDatabase.messageDao.queryByChatId(ownerId, chatId, mem.length > 0 ? CHAT_MESSAGE_PAGE_SIZE : initialLimit);
    const merged = new Map<string, Message>();
    const key = (m: Message) => m.tmpId ?? `id_${m.id}`;
    fromDb.forEach(m => merged.set(key(m), m));
    mem.forEach(m => merged.set(key(m), m));
    return Array.from(merged.values()).sort((a, b) => a.sendTime - b.sendTime);
  }

  
  async getMessagesWithTimeTips(chatId: string): Promise<Message[]> {
    const list = await this.getMessages(chatId);
    
    
    const idMap: Map<number, Message> = new Map<number, Message>();
    for (const m of list) {
      if (m != null && typeof m.id === 'number' && m.id > 0) {
        idMap.set(m.id, m);
      }
    }
    for (const m of list) {
      const qid = m.quoteMessageId != null && m.quoteMessageId > 0 ? m.quoteMessageId : 0;
      if (qid <= 0) continue;
      if (m.quoteMessage != null && m.quoteMessage.id > 0) continue;
      const target = idMap.get(qid);
      if (target == null) continue;
      const name = target.selfSend
        ? ((TokenManager.getNickName() ?? TokenManager.getUserName() ?? '').trim())
        : ((target.senderName ?? '').trim());
      m.quoteMessage = {
        id: target.id,
        sendId: target.sendId,
        sendNickName: name.length > 0 ? name : null,
        content: target.content ?? '',
        type: target.type,
        status: target.status
      };
    }
    const TIME_TIP_INTERVAL_MS = 5 * 60 * 1000;
    const result: Message[] = [];
    let lastTipTime = 0;
    for (const m of list) {
      if (m.sendTime - lastTipTime >= TIME_TIP_INTERVAL_MS) {
        const tipMsg: Message = {
          id: 0 - m.sendTime,
          chatId,
          sendId: 0,
          type: MessageType.TIP_TIME,
          content: formatTimeTip(m.sendTime),
          sendTime: m.sendTime,
          status: 0,
          selfSend: false,
          senderName: null,
          senderAvatar: null
        };
        result.push(tipMsg);
        lastTipTime = m.sendTime;
      }
      
      if (m.status === MessageStatus.RECALL) {
        const tip: Message = {
          id: 0 - (m.sendTime + 1),
          chatId,
          sendId: 0,
          type: MessageType.TIP_TEXT,
          content: m.selfSend ? '[recall_self]' : '[recall_other]',
          sendTime: m.sendTime,
          status: 0,
          selfSend: false,
          senderName: null,
          senderAvatar: null
        };
        result.push(tip);
      } else {
        result.push(m);
      }
    }
    return result;
  }

  async updateChatFromFriend(chatId: string, showName?: string, headImage?: string | null): Promise<void> {
    const chat = chatsMap.get(chatId);
    if (!chat) return;
    const updated = copyChatWith(chat, {
      showName: showName !== undefined ? showName : chat.showName,
      headImage: headImage !== undefined ? headImage : chat.headImage
    });
    chatsMap.set(chatId, updated);
    await ensureDb();
    BoxImDatabase.chatDao.insertOrReplace(updated, getOwnerId());
    GlobalStateManager.notifyRefreshChats();
  }

  async updateChatFromUser(chatId: string, showName?: string, headImage?: string | null): Promise<void> {
    await this.updateChatFromFriend(chatId, showName, headImage);
  }

  openChat(chat: Chat): void {
    const id = chat.id;
    
    const updated = copyChatWith(chat, { unreadCount: 0, atMe: false, atAll: false });
    chatsMap.set(id, updated);
    if (!messagesMap.has(id)) {
      messagesMap.set(id, []);
    }
    recomputeTotalUnreadFromChatsMap();
    void ensureDb().then(async () => {
      await BoxImDatabase.chatDao.insertOrReplace(updated, getOwnerId());
      await recomputeTotalUnreadFromDb();
    });
    void this.bootstrapMessagesIfEmpty(updated);
    this.markAsRead(updated);
    log('Chat', `openChat chatId=${chat.id}`);
  }

  private async bootstrapMessagesIfEmpty(chat: Chat): Promise<void> {
    try {
      await ensureDb();
      const ownerId = getOwnerId();
      const existing = await BoxImDatabase.messageDao.queryByChatId(ownerId, chat.id, 1);
      if (existing.length > 0) {
        return;
      }
      
      if ((chat.localClearedAt ?? 0) > 0) {
        return;
      }
      
      if (chat.type === ChatType.PRIVATE) {
        const res = await loadPrivateOfflineMessagesApi(0);
        if (!isApiSuccess(res) || res.data == null) return;
        const items = res.data;
        const msgs: Message[] = [];
        for (let i = 0; i < items.length; i++) {
          const o = items[i];
          const friendId = o.sendId === ownerId ? (o.recvId ?? 0) : o.sendId;
          const chatId = `private_${friendId}`;
          if (chatId !== chat.id) continue;
          const m: Message = {
            id: o.id,
            chatId: chatId,
            sendId: o.sendId,
            recvId: o.recvId ?? undefined,
            groupId: undefined,
            type: o.type,
            content: o.content ?? '',
            sendTime: o.sendTime,
            status: o.status,
            selfSend: o.sendId === ownerId,
            senderName: o.sendNickName ?? null,
            senderAvatar: o.sendHeadImage ?? null
          };
          if (o.quoteMessageId != null && o.quoteMessageId > 0) {
            m.quoteMessageId = o.quoteMessageId;
          }
          if (o.atUserIds != null && o.atUserIds.length > 0) {
            m.atUserIds = o.atUserIds;
          }
          msgs.push(m);
        }
        if (msgs.length === 0) return;
        await BoxImDatabase.messageDao.insertOrReplaceBatch(msgs, ownerId);
        
        notifyMessageListeners(chat.id);
      } else if (chat.type === ChatType.GROUP) {
        const res = await loadGroupOfflineMessagesApi(0);
        if (!isApiSuccess(res) || res.data == null) return;
        const items = res.data;
        const msgs: Message[] = [];
        for (let i = 0; i < items.length; i++) {
          const o = items[i];
          const gid = o.groupId ?? 0;
          const chatId = `group_${gid}`;
          if (chatId !== chat.id) continue;
          const m: Message = {
            id: o.id,
            chatId: chatId,
            sendId: o.sendId,
            recvId: undefined,
            groupId: gid,
            type: o.type,
            content: o.content ?? '',
            sendTime: o.sendTime,
            status: o.status,
            selfSend: o.sendId === ownerId,
            senderName: o.sendNickName ?? null,
            senderAvatar: o.sendHeadImage ?? null
          };
          if (o.quoteMessageId != null && o.quoteMessageId > 0) {
            m.quoteMessageId = o.quoteMessageId;
          }
          if (o.atUserIds != null && o.atUserIds.length > 0) {
            m.atUserIds = o.atUserIds;
          }
          msgs.push(m);
        }
        if (msgs.length === 0) return;
        await BoxImDatabase.messageDao.insertOrReplaceBatch(msgs, ownerId);
        notifyMessageListeners(chat.id);
      }
    } catch {
    }
  }

  async deleteChat(chatId: string): Promise<void> {
    const ownerId = getOwnerId();
    const chat = chatsMap.get(chatId);
    
    void saveChatDraft(chatId, '');

    
    chatsMap.delete(chatId);
    messagesMap.set(chatId, []);
    notifyMessageListeners(chatId);
    messagesMap.delete(chatId);
    if (activeChatId === chatId) {
      activeChatId = '';
    }

    await ensureDb();
    
    if (ownerId > 0) {
      await BoxImDatabase.messageDao.deleteByChatId(ownerId, chatId);
    }
    await BoxImDatabase.chatDao.deleteById(chatId);
    await recomputeTotalUnreadFromDb();
    GlobalStateManager.notifyChatUpdated(chatId);
  }

  async deleteLocalMessage(chatId: string, messageId: number): Promise<void> {
    await ensureDb();
    const ownerId = getOwnerId();
    if (ownerId <= 0 || chatId.length === 0 || messageId <= 0) {
      return;
    }
    
    const list = messagesMap.get(chatId) ?? [];
    const next = list.filter((m: Message) => m.id !== messageId);
    messagesMap.set(chatId, next);
    notifyMessageListeners(chatId);

    
    await BoxImDatabase.messageDao.deleteById(ownerId, messageId);

    
    const latest = await BoxImDatabase.messageDao.queryByChatId(ownerId, chatId, 1);
    const c = chatsMap.get(chatId);
    if (c) {
      if (latest.length === 0) {
        const updated = copyChatWith(c, { lastContent: null, lastSendTime: 0 });
        chatsMap.set(chatId, updated);
        await BoxImDatabase.chatDao.insertOrReplace(updated, ownerId);
      } else {
        const lm = latest[0];
        const updated = copyChatWith(c, { lastContent: getContentPreview(lm.type, lm.content ?? ''), lastSendTime: lm.sendTime });
        chatsMap.set(chatId, updated);
        await BoxImDatabase.chatDao.insertOrReplace(updated, ownerId);
      }
    }
    GlobalStateManager.notifyRefreshChats();
  }

  async deleteAllMessages(chatId: string): Promise<void> {
    await ensureDb();
    const ownerId = getOwnerId();
    if (ownerId <= 0 || chatId.length === 0) {
      return;
    }

    
    await BoxImDatabase.messageDao.deleteByChatId(ownerId, chatId);

    
    messagesMap.set(chatId, []);
    notifyMessageListeners(chatId);

    
    const c = chatsMap.get(chatId);
    if (c) {
      const updated = copyChatWith(c, {
        lastContent: null,
        lastSendTime: 0,
        unreadCount: 0,
        atMe: false,
        atAll: false,
        localClearedAt: Date.now()
      });
      chatsMap.set(chatId, updated);
      await BoxImDatabase.chatDao.insertOrReplace(updated, ownerId);
    }
    await recomputeTotalUnreadFromDb();
    GlobalStateManager.notifyRefreshChats();
  }

  
  async setChatTop(chatId: string, isTop: boolean): Promise<void> {
    log('ChatRepo', `setChatTop start chatId=${chatId} isTop=${isTop}`);
    let chat = chatsMap.get(chatId);
    if (!chat) {
      await ensureDb();
      await refreshChatsMapFromDao();
      chat = chatsMap.get(chatId);
    }
    if (!chat) return;
    if (chat.type === ChatType.SYSTEM) {
      return;
    }
    let res: ApiResponse<object>;
    try {
      res = chat.type === ChatType.PRIVATE
        ? await setFriendTopApi(chat.targetId, isTop)
        : await setGroupTopApi(chat.targetId, isTop);
    } catch {
      log('ChatRepo', `setChatTop apiError chatId=${chatId}`);
      return;
    }
    if (!isApiSuccess(res)) {
      log('ChatRepo', `setChatTop apiFail chatId=${chatId}`);
      return;
    }
    const updated = copyChatWith(chat, { isTop: isTop });
    chatsMap.set(chatId, updated);
    await ensureDb();
    await BoxImDatabase.chatDao.setTop(chatId, getOwnerId(), isTop);
    log('ChatRepo', `setChatTop ok chatId=${chatId} notifyChatUpdated`);
    GlobalStateManager.notifyChatUpdated(chatId);
  }

  
  async setChatDnd(chatId: string, isDnd: boolean): Promise<void> {
    log('ChatRepo', `setChatDnd start chatId=${chatId} isDnd=${isDnd}`);
    let chat = chatsMap.get(chatId);
    if (!chat) {
      await ensureDb();
      await refreshChatsMapFromDao();
      chat = chatsMap.get(chatId);
    }
    if (!chat) return;
    if (chat.type === ChatType.SYSTEM) {
      return;
    }
    let res: ApiResponse<object>;
    try {
      res = chat.type === ChatType.PRIVATE
        ? await setFriendDndApi(chat.targetId, isDnd)
        : await setGroupDndApi(chat.targetId, isDnd);
    } catch {
      log('ChatRepo', `setChatDnd apiError chatId=${chatId}`);
      return;
    }
    if (!isApiSuccess(res)) {
      log('ChatRepo', `setChatDnd apiFail chatId=${chatId}`);
      return;
    }
    const updated = copyChatWith(chat, { isDnd: isDnd });
    chatsMap.set(chatId, updated);
    await ensureDb();
    await BoxImDatabase.chatDao.setDnd(chatId, getOwnerId(), isDnd);
    log('ChatRepo', `setChatDnd ok chatId=${chatId} notifyChatUpdated`);
    GlobalStateManager.notifyChatUpdated(chatId);
  }

  registerChatMessageListener(chatId: string, onUpdate: () => void): void {
    let set = messageListenersMap.get(chatId);
    if (!set) {
      set = new Set();
      messageListenersMap.set(chatId, set);
    }
    set.add(onUpdate);
  }

  unregisterChatMessageListener(chatId: string, onUpdate: () => void): void {
    const set = messageListenersMap.get(chatId);
    if (set) {
      set.delete(onUpdate);
    }
  }

  async addMessageToChat(chatId: string, message: Message, chat?: Chat, persist: boolean = true): Promise<void> {
    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    if (message.id > 0) {
      const idx = list.findIndex((x: Message) => x.id === message.id);
      if (idx >= 0) {
        const prev = list[idx];
        if (prev.sendTime === message.sendTime && prev.status === message.status && prev.content === message.content) {
          return;
        }
        list[idx] = message;
      } else {
        list.push(message);
      }
    } else if (message.tmpId != null && message.tmpId.length > 0) {
      const ex = findMessageByTmpId(list, message.tmpId);
      if (ex != null) {
        const idx = list.indexOf(ex);
        list[idx] = message;
      } else {
        list.push(message);
      }
    } else {
      list.push(message);
    }
    if (chat) {
      const existing = chatsMap.get(chatId);
      if (existing != null) {
        
        chatsMap.set(chatId, copyChatWith(chat, {
          isDnd: existing.isDnd,
          isTop: existing.isTop,
          unreadCount: existing.unreadCount
        }));
      } else {
        chatsMap.set(chatId, chat);
      }
    }
    const preview = getContentPreview(message.type, message.content);
    const shouldIncUnread = !message.selfSend && activeChatId !== chatId;
    
    const ownerId = getOwnerId();
    const atIds = message.atUserIds ?? null;
    const atMe = (chatId.startsWith('group_') && atIds != null) ? atIds.indexOf(ownerId) >= 0 : false;
    const atAll = (chatId.startsWith('group_') && atIds != null) ? atIds.indexOf(-1) >= 0 : false;
    const prevChat = chatsMap.get(chatId);
    if (prevChat != null) {
      const nextUnread = shouldIncUnread ? (prevChat.unreadCount + 1) : prevChat.unreadCount;
      chatsMap.set(chatId, copyChatWith(prevChat, {
        unreadCount: nextUnread,
        lastContent: preview,
        lastSendTime: message.sendTime,
        atMe: prevChat.atMe || atMe,
        atAll: prevChat.atAll || atAll
      }));
    } else if (chat != null) {
      const nextUnread = shouldIncUnread ? 1 : 0;
      chatsMap.set(chatId, copyChatWith(chat, {
        unreadCount: nextUnread,
        lastContent: preview,
        lastSendTime: message.sendTime,
        isDnd: chat.isDnd,
        isTop: chat.isTop,
        atMe: atMe,
        atAll: atAll
      }));
    }

    
    
    if (bulkSyncDepth <= 0) {
      if (shouldIncUnread) {
        lastUnreadBumpMs = Date.now();
      }
      recomputeTotalUnreadFromChatsMap();
    }

    if (bulkSyncDepth > 0) {
      if (persist) {
        await ensureDb();
        await BoxImDatabase.messageDao.insertOrReplace(message, getOwnerId());
        const persisted = chatsMap.get(chatId);
        if (persisted != null) {
          await BoxImDatabase.chatDao.insertOrReplace(persisted, getOwnerId());
        }
      }
      return;
    }

    if (!persist) {
      if (bulkSyncDepth <= 0) {
        notifyMessageListeners(chatId);
        recomputeTotalUnreadFromChatsMap();
        GlobalStateManager.notifyRefreshChats();
      }
      return;
    }

    await ensureDb();
    await BoxImDatabase.messageDao.insertOrReplace(message, getOwnerId());
    const persistedChat = chatsMap.get(chatId);
    if (persistedChat != null) {
      await BoxImDatabase.chatDao.insertOrReplace(persistedChat, getOwnerId());
    }
    await refreshChatsMapFromDao();
    await recomputeTotalUnreadFromDb();
    notifyMessageListeners(chatId);
    GlobalStateManager.notifyChatUpdated(chatId);
    log('Chat', `addMessage chatId=${chatId} msgId=${message.id} selfSend=${message.selfSend} active=${activeChatId === chatId}`);
  }

  async sendMessage(chat: Chat, content: string, opts?: SendMessageOptions): Promise<Message> {
    const chatId = chat.id;
    const userId = TokenManager.getUserId();
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const qid = opts?.quoteMessageId != null && opts.quoteMessageId > 0 ? opts.quoteMessageId : undefined;
    const snap = opts?.quoteSnapshot ?? undefined;
    const atIds = opts?.atUserIds != null && opts.atUserIds.length > 0 ? opts.atUserIds : undefined;

    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: userId,
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: MessageType.TEXT,
      content,
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    if (qid != null) {
      msg.quoteMessageId = qid;
    }
    if (snap != null) {
      msg.quoteMessage = snap;
    }
    if (atIds != null) {
      msg.atUserIds = atIds;
    }
    if (opts?.receipt === true) {
      msg.receipt = true;
    }

    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    const preview = getContentPreview(MessageType.TEXT, content);
    updateChatLastMessage(chatId, preview, now);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: content, type: MessageType.TEXT };
    } else {
      req = { recvId: chat.targetId, content: content, type: MessageType.TEXT };
    }
    if (qid != null) {
      req.quoteMessageId = qid;
    }
    if (atIds != null) {
      req.atUserIds = atIds;
    }
    if (opts?.receipt === true) {
      req.receipt = true;
    }

    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
          if (res.data.quoteMessage != null) {
            m.quoteMessage = mapQuoteInfo(res.data.quoteMessage);
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(MessageType.TEXT, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(async () => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
        try {
          await ensureDb();
          BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
        } catch {
        }
      }
    });

    return Promise.resolve(msg);
  }

  async forwardMessage(chat: Chat, source: Message): Promise<Message> {
    const chatId = chat.id;
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const ctype = source.type;
    const ccontent = source.content ?? '';
    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: TokenManager.getUserId(),
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: ctype,
      content: ccontent,
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    updateChatLastMessage(chatId, getContentPreview(ctype, ccontent), now);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: ccontent, type: ctype };
    } else {
      req = { recvId: chat.targetId, content: ccontent, type: ctype };
    }
    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(ctype, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(() => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
      }
    });
    return Promise.resolve(msg);
  }

  async sendImageMessage(chat: Chat, fileUri: string): Promise<Message> {
    const chatId = chat.id;
    const userId = TokenManager.getUserId();
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: userId,
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: MessageType.IMAGE,
      content: '',
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    const preview = getContentPreview(MessageType.IMAGE, '');
    updateChatLastMessage(chatId, preview, now);
    notifyMessageListeners(chatId);

    const uploadRes = await uploadImageFileApi(fileUri);
    const arr0 = messagesMap.get(chatId) ?? [];
    const pending = findMessageByTmpId(arr0, tmpId);
    if (!pending) {
      return msg;
    }
    if (!isApiSuccess(uploadRes) || uploadRes.data == null || !(uploadRes.data.originUrl != null && uploadRes.data.originUrl.length > 0)) {
      pending.status = MessageStatus.FAILED;
      notifyMessageListeners(chatId);
      return pending;
    }
    const origin = uploadRes.data.originUrl ?? '';
    const thumb = uploadRes.data.thumbUrl ?? '';
    const content = JSON.stringify({ url: origin, thumbUrl: thumb });
    pending.content = content;
    const previewOk = getContentPreview(MessageType.IMAGE, content);
    updateChatLastMessage(chatId, previewOk, pending.sendTime);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: content, type: MessageType.IMAGE };
    } else {
      req = { recvId: chat.targetId, content: content, type: MessageType.IMAGE };
    }
    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(MessageType.IMAGE, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(() => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
      }
    });

    return pending;
  }

  async sendVideoMessage(chat: Chat, fileUri: string): Promise<Message> {
    const chatId = chat.id;
    const userId = TokenManager.getUserId();
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: userId,
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: MessageType.VIDEO,
      content: '',
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    updateChatLastMessage(chatId, getContentPreview(MessageType.VIDEO, ''), now);
    notifyMessageListeners(chatId);

    const uploadRes = await uploadVideoFileApi(fileUri);
    const arr0 = messagesMap.get(chatId) ?? [];
    const pending = findMessageByTmpId(arr0, tmpId);
    if (!pending) {
      return msg;
    }
    if (!isApiSuccess(uploadRes) || uploadRes.data == null) {
      pending.status = MessageStatus.FAILED;
      notifyMessageListeners(chatId);
      return pending;
    }
    const d = uploadRes.data;
    const videoUrl = (d.videoUrl ?? d.url ?? '').trim();
    if (videoUrl.length === 0) {
      pending.status = MessageStatus.FAILED;
      notifyMessageListeners(chatId);
      return pending;
    }
    const coverUrl = (d.coverUrl != null && d.coverUrl.length > 0) ? d.coverUrl.trim() : videoUrl;
    const durationVal = d.duration != null ? Math.round(d.duration as number) : 0;
    const content = JSON.stringify({
      videoUrl: videoUrl,
      coverUrl: coverUrl,
      duration: durationVal
    });
    pending.content = content;
    updateChatLastMessage(chatId, getContentPreview(MessageType.VIDEO, content), pending.sendTime);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: content, type: MessageType.VIDEO };
    } else {
      req = { recvId: chat.targetId, content: content, type: MessageType.VIDEO };
    }
    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(MessageType.VIDEO, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(() => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
      }
    });

    return pending;
  }

  async sendFileMessage(chat: Chat, fileUri: string, displayName: string, fileSizeBytes: number): Promise<Message> {
    const chatId = chat.id;
    const userId = TokenManager.getUserId();
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const safeName = displayName.length > 0 ? displayName : 'file';
    const placeholder = JSON.stringify({ name: safeName, size: fileSizeBytes, url: '' });
    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: userId,
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: MessageType.FILE,
      content: placeholder,
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    updateChatLastMessage(chatId, getContentPreview(MessageType.FILE, placeholder), now);
    notifyMessageListeners(chatId);

    const uploadRes = await uploadBinaryFileApi(fileUri, safeName);
    const arr0 = messagesMap.get(chatId) ?? [];
    const pending = findMessageByTmpId(arr0, tmpId);
    if (!pending) {
      return msg;
    }
    if (!isApiSuccess(uploadRes) || uploadRes.data == null || uploadRes.data.length === 0) {
      pending.status = MessageStatus.FAILED;
      notifyMessageListeners(chatId);
      return pending;
    }
    const url = uploadRes.data.trim();
    const content = JSON.stringify({ name: safeName, size: fileSizeBytes, url: url });
    pending.content = content;
    updateChatLastMessage(chatId, getContentPreview(MessageType.FILE, content), pending.sendTime);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: content, type: MessageType.FILE };
    } else {
      req = { recvId: chat.targetId, content: content, type: MessageType.FILE };
    }
    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(MessageType.FILE, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(() => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
      }
    });

    return pending;
  }

  async sendAudioMessage(chat: Chat, fileUri: string, durationSec: number): Promise<Message> {
    const chatId = chat.id;
    const userId = TokenManager.getUserId();
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const dur = durationSec < 1 ? 1 : Math.round(durationSec);
    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: userId,
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: MessageType.AUDIO,
      content: '',
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    updateChatLastMessage(chatId, getContentPreview(MessageType.AUDIO, ''), now);
    notifyMessageListeners(chatId);

    const uploadRes = await uploadBinaryFileApi(fileUri, 'voice.m4a');
    const arr0 = messagesMap.get(chatId) ?? [];
    const pending = findMessageByTmpId(arr0, tmpId);
    if (!pending) {
      return msg;
    }
    if (!isApiSuccess(uploadRes) || uploadRes.data == null || uploadRes.data.length === 0) {
      pending.status = MessageStatus.FAILED;
      notifyMessageListeners(chatId);
      return pending;
    }
    const url = uploadRes.data.trim();
    const content = JSON.stringify({ url: url, duration: dur });
    pending.content = content;
    updateChatLastMessage(chatId, getContentPreview(MessageType.AUDIO, content), pending.sendTime);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: content, type: MessageType.AUDIO };
    } else {
      req = { recvId: chat.targetId, content: content, type: MessageType.AUDIO };
    }
    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(MessageType.AUDIO, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(() => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
      }
    });

    return pending;
  }

  async sendLocationMessage(chat: Chat, contentJson: string, opts?: SendMessageOptions): Promise<Message> {
    const chatId = chat.id;
    const userId = TokenManager.getUserId();
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const content = contentJson;
    const qid = opts?.quoteMessageId != null && opts.quoteMessageId > 0 ? opts.quoteMessageId : undefined;
    const snap = opts?.quoteSnapshot ?? undefined;

    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: userId,
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: MessageType.LOCATION,
      content,
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    if (qid != null) {
      msg.quoteMessageId = qid;
    }
    if (snap != null) {
      msg.quoteMessage = snap;
    }

    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    const preview = getContentPreview(MessageType.LOCATION, content);
    updateChatLastMessage(chatId, preview, now);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: content, type: MessageType.LOCATION };
    } else {
      req = { recvId: chat.targetId, content: content, type: MessageType.LOCATION };
    }
    if (qid != null) {
      req.quoteMessageId = qid;
    }

    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
          if (res.data.quoteMessage != null) {
            m.quoteMessage = mapQuoteInfo(res.data.quoteMessage);
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(MessageType.LOCATION, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(() => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
      }
    });

    return Promise.resolve(msg);
  }

  async sendStickerMessage(chat: Chat, stickerContentJson: string, opts?: SendMessageOptions): Promise<Message> {
    const chatId = chat.id;
    const userId = TokenManager.getUserId();
    const tmpId = `tmp_${Date.now()}_${Math.random().toString(36).slice(2)}`;
    const now = Date.now();
    const qid = opts?.quoteMessageId != null && opts.quoteMessageId > 0 ? opts.quoteMessageId : undefined;
    const snap = opts?.quoteSnapshot ?? undefined;
    const atIds = opts?.atUserIds != null && opts.atUserIds.length > 0 ? opts.atUserIds : undefined;

    const msg: Message = {
      id: 0,
      chatId,
      tmpId,
      sendId: userId,
      recvId: chat.type === ChatType.PRIVATE ? chat.targetId : undefined,
      groupId: chat.type === ChatType.GROUP ? chat.targetId : undefined,
      type: MessageType.STICKER,
      content: stickerContentJson,
      sendTime: now,
      status: MessageStatus.SENDING,
      selfSend: true,
      senderName: null,
      senderAvatar: null
    };
    if (qid != null) {
      msg.quoteMessageId = qid;
    }
    if (snap != null) {
      msg.quoteMessage = snap;
    }
    if (atIds != null) {
      msg.atUserIds = atIds;
    }
    if (opts?.receipt === true) {
      msg.receipt = true;
    }

    let list = messagesMap.get(chatId);
    if (!list) {
      list = [];
      messagesMap.set(chatId, list);
    }
    list.push(msg);
    const preview = getContentPreview(MessageType.STICKER, stickerContentJson);
    updateChatLastMessage(chatId, preview, now);
    notifyMessageListeners(chatId);

    const isGroup = chat.type === ChatType.GROUP;
    let req: MessageRequest;
    if (isGroup) {
      req = { groupId: chat.targetId, content: stickerContentJson, type: MessageType.STICKER };
    } else {
      req = { recvId: chat.targetId, content: stickerContentJson, type: MessageType.STICKER };
    }
    if (qid != null) {
      req.quoteMessageId = qid;
    }
    if (atIds != null) {
      req.atUserIds = atIds;
    }
    if (opts?.receipt === true) {
      req.receipt = true;
    }

    const sendApi = isGroup ? sendGroupMessageApi : sendPrivateMessageApi;
    sendApi(req).then(async (res) => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        if (isApiSuccess(res) && res.data) {
          m.id = res.data.id;
          m.sendTime = res.data.sendTime;
          m.status = res.data.status;
          m.tmpId = null;
          if (res.data.content != null) {
            m.content = res.data.content;
          }
          if (res.data.quoteMessage != null) {
            m.quoteMessage = mapQuoteInfo(res.data.quoteMessage);
          }
        } else {
          m.status = MessageStatus.FAILED;
        }
        updateChatLastMessage(chatId, getContentPreview(MessageType.STICKER, m.content), m.sendTime);
        notifyMessageListeners(chatId);
        await ensureDb();
        BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
      }
    }).catch(() => {
      const arr = messagesMap.get(chatId) ?? [];
      const m = findMessageByTmpId(arr, tmpId);
      if (m) {
        m.status = MessageStatus.FAILED;
        notifyMessageListeners(chatId);
      }
    });

    return Promise.resolve(msg);
  }

  async markAsRead(chat: Chat): Promise<void> {
    
    const current = chatsMap.get(chat.id) ?? chat;
    if ((current.unreadCount ?? 0) <= 0) {
      return;
    }
    const isGroup = chat.type === ChatType.GROUP;
    const api = isGroup ? markGroupAsReadApi(chat.targetId) : markPrivateAsReadApi(chat.targetId);
    try {
      await api;
    } catch {
    }
    const c = chatsMap.get(chat.id);
    if (c) {
      const updated = copyChatWith(c, { unreadCount: 0 });
      chatsMap.set(chat.id, updated);
      await ensureDb();
      await BoxImDatabase.chatDao.insertOrReplace(updated, getOwnerId());
    }
    await recomputeTotalUnreadFromDb();
  }

  async loadEntireChatHistoryForSearch(chatId: string): Promise<Message[]> {
    await ensureDb();
    const MAX_ROUNDS = 2000;
    for (let round = 0; round < MAX_ROUNDS; round++) {
      const list = await this.getMessages(chatId);
      if (list.length === 0) {
        break;
      }
      const oldest = list[0].sendTime;
      const n = await this.loadOlderMessagesBefore(chatId, oldest);
      if (n === 0) {
        break;
      }
    }
    return await this.getMessages(chatId);
  }

  async loadOlderMessagesBefore(chatId: string, oldestSendTimeExclusive: number): Promise<number> {
    await ensureDb();
    const ownerId = getOwnerId();
    const batch = await BoxImDatabase.messageDao.queryByChatId(ownerId, chatId, CHAT_MESSAGE_PAGE_SIZE,
      oldestSendTimeExclusive);
    if (batch.length === 0) {
      return 0;
    }
    let list = messagesMap.get(chatId) ?? [];
    for (const m of batch) {
      const dup = list.some((x: Message) =>
        (m.id > 0 && x.id === m.id) || (m.tmpId != null && m.tmpId.length > 0 && x.tmpId === m.tmpId));
      if (!dup) {
        list.push(m);
      }
    }
    list.sort((a: Message, b: Message) => a.sendTime - b.sendTime);
    messagesMap.set(chatId, list);
    notifyMessageListeners(chatId);
    return batch.length;
  }

  async recallMessage(chat: Chat, messageId: number): Promise<boolean> {
    const isGroup = chat.type === ChatType.GROUP;
    const api = isGroup ? recallGroupMessageApi(messageId) : recallPrivateMessageApi(messageId);
    const res = await api;
    if (!isApiSuccess(res)) return false;
    const list = messagesMap.get(chat.id) ?? [];
    const m = list.find(x => x.id === messageId);
    if (m) {
      m.status = MessageStatus.RECALL;
      notifyMessageListeners(chat.id);
      await ensureDb();
      BoxImDatabase.messageDao.insertOrReplace(m, getOwnerId());
    }
    return true;
  }

  async applyReceiptFromWs(chatId: string, messageId: number, readedCount: number, receiptOk: boolean): Promise<void> {
    const list = messagesMap.get(chatId) ?? [];
    const m = list.find(x => x.id === messageId);
    if (m) {
      m.readedCount = readedCount;
      m.receiptOk = receiptOk;
      notifyMessageListeners(chatId);
    }
    await ensureDb();
    const ownerId = getOwnerId();
    if (ownerId > 0) {
      await BoxImDatabase.messageDao.updateReceipt(ownerId, messageId, readedCount, receiptOk);
    }
  }

  async applyRecallFromWs(chatId: string, recalledMessageId: number, recallSenderId: number, recallSenderNickName?: string | null, eventSendTime?: number): Promise<void> {
    const list = messagesMap.get(chatId) ?? [];
    const target = list.find(x => x.id === recalledMessageId);
    if (target) {
      target.status = MessageStatus.RECALL;
      
      for (let i = 0; i < list.length; i++) {
        const qm = list[i].quoteMessage;
        if (qm != null && qm.id === recalledMessageId) {
          qm.status = MessageStatus.RECALL;
        }
      }
      notifyMessageListeners(chatId);
    }
    await ensureDb();
    const ownerId = getOwnerId();
    if (ownerId <= 0) {
      return;
    }
    
    let shouldUpdatePreview = false;
    if (list.length > 0) {
      let latest: Message | null = null;
      for (let i = 0; i < list.length; i++) {
        const m = list[i];
        if (latest == null || m.sendTime > latest.sendTime) {
          latest = m;
        }
      }
      shouldUpdatePreview = latest != null && latest.id === recalledMessageId;
    }
    await BoxImDatabase.messageDao.updateStatus(chatId, recalledMessageId, MessageStatus.RECALL);
    if (shouldUpdatePreview) {
      const c = chatsMap.get(chatId);
      if (c) {
        const t = eventSendTime != null && eventSendTime > 0 ? eventSendTime : Date.now();
        const updated = copyChatWith(c, { lastContent: getContentPreview(MessageType.RECALL, ''), lastSendTime: t });
        chatsMap.set(chatId, updated);
        await BoxImDatabase.chatDao.insertOrReplace(updated, ownerId);
        if (bulkSyncDepth <= 0) {
          await refreshChatsMapFromDao();
          await recomputeTotalUnreadFromDb();
          GlobalStateManager.notifyChatUpdated(chatId);
        }
      }
    }
  }

  
  async applyReadedFromWs(chatId: string, resetAt: boolean): Promise<void> {
    await ensureDb();
    const ownerId = getOwnerId();
    if (ownerId <= 0) return;
    const c = chatsMap.get(chatId);
    if (c) {
      const updated = copyChatWith(c, { unreadCount: 0, atMe: resetAt ? false : c.atMe, atAll: resetAt ? false : c.atAll });
      chatsMap.set(chatId, updated);
      await BoxImDatabase.chatDao.insertOrReplace(updated, ownerId);
    } else {
      
      await refreshChatsMapFromDao();
    }
    if (bulkSyncDepth <= 0) {
      await refreshChatsMapFromDao();
      await recomputeTotalUnreadFromDb();
      GlobalStateManager.notifyChatUpdated(chatId);
    }
  }

  
  async applyPrivateReceiptFromWs(chatId: string, maxIdInclusive?: number): Promise<void> {
    const list = messagesMap.get(chatId) ?? [];
    const maxId = maxIdInclusive != null && maxIdInclusive > 0 ? maxIdInclusive : Number.MAX_SAFE_INTEGER;
    let changed = false;
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      if (m.selfSend && m.id > 0 && m.id <= maxId && m.status !== MessageStatus.READED) {
        m.status = MessageStatus.READED;
        changed = true;
      }
    }
    if (changed) {
      notifyMessageListeners(chatId);
    }
    await ensureDb();
    const ownerId = getOwnerId();
    if (ownerId > 0) {
      await BoxImDatabase.messageDao.markSelfMessagesReadUpTo(ownerId, chatId, maxId);
    }
  }

  async clearAllLocalMessagesAndChats(): Promise<void> {
    const ownerId = getOwnerId();
    if (ownerId <= 0) {
      return;
    }
    chatsMap.clear();
    const listenerIds = Array.from(messageListenersMap.keys());
    messagesMap.clear();
    for (let i = 0; i < listenerIds.length; i++) {
      messagesMap.set(listenerIds[i], []);
      notifyMessageListeners(listenerIds[i]);
    }
    await ensureDb();
    await BoxImDatabase.messageDao.deleteAllForOwner(ownerId);
    await BoxImDatabase.chatDao.deleteAllForOwner(ownerId);
    await recomputeTotalUnreadFromDb();
    GlobalStateManager.notifyRefreshChats();
  }

  async loadOfflineMessages(): Promise<void> {
    const t0 = Date.now();
    log('OfflinePerf', `start t=${t0}`);
    beginBulkSync();
    await ensureDb();
    const ownerId = getOwnerId();
    if (ownerId <= 0) {
      log('OfflinePerf', 'skip ownerId=0');
      endBulkSync();
      return;
    }
    const tMin0 = Date.now();
    const minPrivateId = await BoxImDatabase.messageDao.getMaxMessageIdForPrivateChats(ownerId);
    const minGroupId = await BoxImDatabase.messageDao.getMaxMessageIdForGroupChats(ownerId);
    const tMin1 = Date.now();
    log('OfflinePerf', `minId private=${minPrivateId} group=${minGroupId} costMs=${tMin1 - tMin0}`);
    const chatsToPersist: Map<string, Chat> = new Map();
    const messagesToPersist: Message[] = [];
    const tHttp0 = Date.now();
    log('OfflineHttp', `request start privateMinId=${minPrivateId} groupMinId=${minGroupId}`);
    const p1 = loadPrivateOfflineMessagesApi(minPrivateId);
    const p2 = loadGroupOfflineMessagesApi(minGroupId);
    const tAfterCall = Date.now();
    log('OfflineHttp', `after call costMs=${tAfterCall - tHttp0}`);
    const privateRes = await p1;
    const tPrivateRes = Date.now();
    log('OfflineHttp', `private awaited costMs=${tPrivateRes - tHttp0}`);
    const groupRes = await p2;
    const tGroupRes = Date.now();
    log('OfflineHttp', `group awaited costMs=${tGroupRes - tHttp0}`);
    const tHttp1 = Date.now();
    log('OfflineHttp', `request done costMs=${tHttp1 - tHttp0}`);
    const toMsg = (o: OfflineMessageItem, chatId: string, selfSend: boolean): Message => {
      const msg: Message = {
        id: o.id,
        chatId: chatId,
        sendId: o.sendId,
        recvId: o.recvId ?? undefined,
        groupId: o.groupId ?? undefined,
        type: o.type,
        content: o.content ?? '',
        sendTime: o.sendTime,
        status: o.status,
        selfSend: selfSend,
        senderName: o.sendNickName ?? null,
        senderAvatar: o.sendHeadImage ?? null
      };
      if (o.quoteMessageId != null && o.quoteMessageId > 0) {
        msg.quoteMessageId = o.quoteMessageId;
      }
      if (o.atUserIds != null && o.atUserIds.length > 0) {
        msg.atUserIds = o.atUserIds;
      }
      return msg;
    };
    let privateCount = 0;
    let groupCount = 0;
    let privateStateCount = 0;
    let groupStateCount = 0;
    const tLoop0 = Date.now();
    
    const tTouch0 = Date.now();
    const privateLen = (isApiSuccess(privateRes) && privateRes.data) ? privateRes.data.length : 0;
    const tTouch1 = Date.now();
    const groupLen = (isApiSuccess(groupRes) && groupRes.data) ? groupRes.data.length : 0;
    const tTouch2 = Date.now();
    log('OfflinePerf', `touch data len private=${privateLen} costMs=${tTouch1 - tTouch0} group=${groupLen} costMs=${tTouch2 - tTouch1}`);

    
    const latestByChat: Map<string, Message> = new Map();
    const unreadIncByChat: Map<string, number> = new Map();
    const incUnread = (chatId: string): void => {
      const prev = unreadIncByChat.get(chatId) ?? 0;
      unreadIncByChat.set(chatId, prev + 1);
    };
    const updateLatest = (chatId: string, msg: Message): void => {
      const prev = latestByChat.get(chatId);
      if (prev == null || msg.sendTime > prev.sendTime) {
        latestByChat.set(chatId, msg);
      }
    };
    let tPrivateDone = 0;
    let tGroupDone = 0;
    let tStateCostPrivate = 0;
    let tStateCostGroup = 0;
    let privateStateReaded = 0;
    let privateStateReceipt = 0;
    let privateStateRecall = 0;
    let groupStateReaded = 0;
    let groupStateReceipt = 0;
    let groupStateRecall = 0;
    if (privateLen > 0 && isApiSuccess(privateRes) && privateRes.data) {
      privateCount = privateLen;
      log('Offline', `privateOffline count=${privateCount}`);
      for (const o of privateRes.data) {
        
        if (o.type === MessageType.READED || o.type === MessageType.RECEIPT || o.type === MessageType.RECALL) {
          privateStateCount++;
          const friendId = o.sendId === ownerId ? (o.recvId ?? 0) : o.sendId;
          const chatId = `private_${friendId}`;
          const st0 = Date.now();
          if (o.type === MessageType.RECALL) {
            privateStateRecall++;
            const recalledId = Number(o.content ?? '') || 0;
            if (recalledId > 0) {
              await this.applyRecallFromWs(chatId, recalledId, o.sendId, o.sendNickName ?? null, o.sendTime);
            }
          } else if (o.type === MessageType.READED) {
            privateStateReaded++;
            await this.applyReadedFromWs(chatId, false);
          } else if (o.type === MessageType.RECEIPT) {
            privateStateReceipt++;
            const maxId = Number(o.content ?? '') || 0;
            await this.applyPrivateReceiptFromWs(chatId, maxId > 0 ? maxId : undefined);
          }
          tStateCostPrivate += (Date.now() - st0);
          continue;
        }
        const friendId = o.sendId === ownerId ? (o.recvId ?? 0) : o.sendId;
        const chatId = `private_${friendId}`;
        if (!chatsMap.has(chatId)) {
          const chat: Chat = {
            id: chatId,
            type: ChatType.PRIVATE,
            targetId: friendId,
            
            showName: '',
            headImage: null,
            
            lastContent: getContentPreview(o.type, o.content ?? ''),
            lastSendTime: o.sendTime,
            unreadCount: 0,
            isDnd: false,
            isTop: false,
            atMe: false,
            atAll: false
          };
          chatsMap.set(chatId, chat);
          chatsToPersist.set(chatId, chat);
        }
        const msg = toMsg(o, chatId, o.sendId === ownerId);
        
        
        updateLatest(chatId, msg);
        if (!msg.selfSend) {
          incUnread(chatId);
        }
        messagesToPersist.push(msg);
      }
    }
    tPrivateDone = Date.now();
    if (groupLen > 0 && isApiSuccess(groupRes) && groupRes.data) {
      groupCount = groupLen;
      log('Offline', `groupOffline count=${groupCount}`);
      for (const o of groupRes.data) {
        
        if (o.type === MessageType.READED || o.type === MessageType.RECEIPT || o.type === MessageType.RECALL) {
          groupStateCount++;
          const gid = o.groupId ?? 0;
          const chatId = `group_${gid}`;
          if (gid > 0) {
            const st0 = Date.now();
            if (o.type === MessageType.RECALL) {
              groupStateRecall++;
              const recalledId = Number(o.content ?? '') || 0;
              if (recalledId > 0) {
                await this.applyRecallFromWs(chatId, recalledId, o.sendId, o.sendNickName ?? null, o.sendTime);
              }
            } else if (o.type === MessageType.READED) {
              groupStateReaded++;
              await this.applyReadedFromWs(chatId, true);
            } else if (o.type === MessageType.RECEIPT) {
              groupStateReceipt++;
              
              const readedCount = o.readedCount ?? 0;
              const receiptOk = o.receiptOk === true;
              await this.applyReceiptFromWs(chatId, o.id, readedCount, receiptOk);
            }
            tStateCostGroup += (Date.now() - st0);
          }
          continue;
        }
        const gid = o.groupId ?? 0;
        const chatId = `group_${gid}`;
        if (!chatsMap.has(chatId)) {
          const chat: Chat = {
            id: chatId,
            type: ChatType.GROUP,
            targetId: gid,
            showName: '',
            headImage: null,
            lastContent: getContentPreview(o.type, o.content ?? ''),
            lastSendTime: o.sendTime,
            unreadCount: 0,
            isDnd: false,
            isTop: false,
            atMe: false,
            atAll: false
          };
          chatsMap.set(chatId, chat);
          chatsToPersist.set(chatId, chat);
        }
        const msg = toMsg(o, chatId, o.sendId === ownerId);
        updateLatest(chatId, msg);
        if (!msg.selfSend) {
          incUnread(chatId);
        }
        messagesToPersist.push(msg);
      }
    }
    
    unreadIncByChat.forEach((inc: number, chatId: string) => {
      const prevChat = chatsMap.get(chatId);
      if (prevChat != null && inc > 0) {
        chatsMap.set(chatId, copyChatWith(prevChat, { unreadCount: prevChat.unreadCount + inc }));
        
        const p = chatsToPersist.get(chatId);
        if (p != null) {
          chatsToPersist.set(chatId, copyChatWith(p, { unreadCount: (p.unreadCount ?? 0) + inc }));
        }
      }
    });
    tGroupDone = Date.now();
    const tLoop1 = Date.now();
    log('OfflinePerf',
      `loop done private=${privateCount} group=${groupCount} statePrivate=${privateStateCount} stateGroup=${groupStateCount} ` +
      `persistMessages=${messagesToPersist.length} persistChats=${chatsToPersist.size} costMs=${tLoop1 - tLoop0} ` +
      `privateCostMs=${tPrivateDone > 0 ? (tPrivateDone - tLoop0) : -1} ` +
      `groupCostMs=${(tGroupDone > 0 && tPrivateDone > 0) ? (tGroupDone - tPrivateDone) : -1} ` +
      `stateCostMsPrivate=${tStateCostPrivate} stateCostMsGroup=${tStateCostGroup} ` +
      `stateBreakdownPrivate(r=${privateStateReaded},p=${privateStateReceipt},c=${privateStateRecall}) ` +
      `stateBreakdownGroup(r=${groupStateReaded},p=${groupStateReceipt},c=${groupStateRecall})`);
    
    chatsToPersist.forEach((c: Chat, chatId: string) => {
      const latest = latestByChat.get(chatId) ?? null;
      if (latest == null) {
        return;
      }
      const preview = getContentPreview(latest.type, latest.content);
      const prevChat = chatsMap.get(chatId);
      if (prevChat != null) {
        const updated = copyChatWith(prevChat, { lastContent: preview, lastSendTime: latest.sendTime });
        chatsMap.set(chatId, updated);
        chatsToPersist.set(chatId, updated);
      }
    });
    
    await ensureDb();
    const tDbChat0 = Date.now();
    for (const c of chatsToPersist.values()) {
      await BoxImDatabase.chatDao.insertOrReplace(c, ownerId);
    }
    const tDbChat1 = Date.now();
    log('OfflineDb', `insert chats done count=${chatsToPersist.size} costMs=${tDbChat1 - tDbChat0}`);
    const tDbMsg0 = Date.now();
    await BoxImDatabase.messageDao.insertOrReplaceBatch(messagesToPersist, ownerId);
    const tDbMsg1 = Date.now();
    log('OfflineDb', `insert messages done count=${messagesToPersist.length} costMs=${tDbMsg1 - tDbMsg0}`);
    const t1 = Date.now();
    log('OfflinePerf', `done totalMs=${t1 - t0}`);
    log('Offline', 'loadOfflineMessages done');
    endBulkSync();
  }

  async searchMessagesLocal(keyword: string, maxChats: number = 80): Promise<ChatMessageSearchResult[]> {
    const q = keyword.trim().toLowerCase();
    if (q.length === 0) {
      return [];
    }
    await ensureDb();
    const ownerId = getOwnerId();
    const recentLimit = 100;
    const textSearch: MessageGlobalTextSearchResult =
      await BoxImDatabase.messageDao.searchTextMessagesGlobal(ownerId, q, recentLimit);
    const matchCountByChat = textSearch.matchCountByChat;
    const recentMatches = textSearch.recentMatches;
    if (recentMatches.length === 0) {
      return [];
    }
    const chats = await this.getChats();
    const chatMap: Map<string, Chat> = new Map();
    for (let i = 0; i < chats.length; i++) {
      chatMap.set(chats[i].id, chats[i]);
    }
    const order: string[] = [];
    const byChat: Map<string, MessageSearchHitEntity[]> = new Map();
    for (let j = 0; j < recentMatches.length; j++) {
      const h = recentMatches[j];
      if (!byChat.has(h.chatId)) {
        byChat.set(h.chatId, []);
        order.push(h.chatId);
      }
      byChat.get(h.chatId)!.push(h);
    }
    const out: ChatMessageSearchResult[] = [];
    for (let k = 0; k < order.length; k++) {
      const chatId = order[k];
      const arr = byChat.get(chatId);
      if (arr == null || arr.length === 0) {
        continue;
      }
      const latest = arr[0];
      const chat = chatMap.get(chatId);
      const fullCount = matchCountByChat.get(chatId) ?? arr.length;
      out.push({
        chatId: chatId,
        showName: chat != null ? chat.showName : chatId,
        headImage: chat != null ? chat.headImage : null,
        matchCount: fullCount,
        messageId: latest.messageId,
        sendTime: latest.sendTime,
        previewText: latest.content
      });
    }
    out.sort((a: ChatMessageSearchResult, b: ChatMessageSearchResult) => b.sendTime - a.sendTime);
    return out.slice(0, maxChats);
  }

  async ensureMessageInList(chatId: string, messageId: number): Promise<void> {
    if (messageId <= 0 || chatId.length === 0) {
      return;
    }
    await ensureDb();
    const MAX_ROUNDS = 160;
    for (let r = 0; r < MAX_ROUNDS; r++) {
      const list = await this.getMessages(chatId);
      for (let i = 0; i < list.length; i++) {
        if (list[i].id === messageId) {
          return;
        }
      }
      if (list.length === 0) {
        return;
      }
      const oldest = list[0].sendTime;
      const n = await this.loadOlderMessagesBefore(chatId, oldest);
      if (n <= 0) {
        return;
      }
    }
  }

  private chatHistoryKeywordMatchesMessage(m: Message, keywordLower: string): boolean {
    if (m.status === MessageStatus.RECALL) {
      return false;
    }
    const t = m.type;
    if (t === MessageType.TEXT) {
      const c = (m.content ?? '').toLowerCase();
      return c.indexOf(keywordLower) >= 0;
    }
    if (t === MessageType.FILE) {
      const raw = m.content ?? '';
      try {
        const o = JSON.parse(raw) as Record<string, string>;
        const nameVal = o['name'];
        const name = nameVal != null ? String(nameVal).toLowerCase() : '';
        return name.indexOf(keywordLower) >= 0;
      } catch {
        return raw.toLowerCase().indexOf(keywordLower) >= 0;
      }
    }
    return false;
  }

  async searchMessagesInChat(chatId: string, keyword: string, limit: number = 50): Promise<Message[]> {
    const q = keyword.trim().toLowerCase();
    if (q.length === 0 || chatId.length === 0) {
      return [];
    }
    await ensureDb();
    const byId: Map<number, Message> = new Map();
    const MAX_ROUNDS = 200;
    for (let r = 0; r < MAX_ROUNDS; r++) {
      const list = await this.getMessages(chatId);
      for (let i = 0; i < list.length; i++) {
        const m = list[i];
        if (m.id <= 0) {
          continue;
        }
        if (this.chatHistoryKeywordMatchesMessage(m, q)) {
          byId.set(m.id, m);
        }
      }
      if (byId.size >= limit) {
        break;
      }
      if (list.length === 0) {
        break;
      }
      const oldest = list[0].sendTime;
      const n = await this.loadOlderMessagesBefore(chatId, oldest);
      if (n <= 0) {
        break;
      }
    }
    const arr: Message[] = [];
    const ids = Array.from(byId.keys());
    for (let i = 0; i < ids.length; i++) {
      const msg = byId.get(ids[i]);
      if (msg != null) {
        arr.push(msg);
      }
    }
    arr.sort((a: Message, b: Message) => b.sendTime - a.sendTime);
    if (arr.length <= limit) {
      return arr;
    }
    return arr.slice(0, limit);
  }
}

export const chatRepository: ChatRepository = new ChatRepositoryImpl();


if (!unreadDbSyncListenerAdded) {
  unreadDbSyncListenerAdded = true;
  let pendingTimer: number = -1;
  let seq: number = 0;
  GlobalStateManager.addRefreshChatsListener(() => {
    seq++;
    const my = seq;
    if (pendingTimer >= 0) {
      clearTimeout(pendingTimer);
      pendingTimer = -1;
    }
    const tid = setTimeout((): void => {
      pendingTimer = -1;
      if (my !== seq) return;
      void recomputeTotalUnreadFromDb();
    }, 250);
    pendingTimer = typeof tid === 'number' ? tid : -1;
  });
}

GlobalStateManager.addNewChatMessageListener((p: NewChatMessagePayload) => {
  void chatRepository.addMessageToChat(p.chatId, p.message, p.chat);
});
AppStateManager.registerOfflineMessagesLoader(() => chatRepository.loadOfflineMessages());
