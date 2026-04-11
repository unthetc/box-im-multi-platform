
import type { Chat } from '../domain/model/Chat';
import type { Message, QuoteMessageRef } from '../domain/model/Message';
import { MessageStatus, MessageType } from '../common/constants/MessageConstants';
import { ChatType } from '../domain/model/Chat';
import { log } from '../common/util/Logger';


export interface IRdbStore {
  executeSql(sql: string, args?: Array<string | number>): void;
  
  querySql?(sql: string, args?: Array<string | number>): Promise<IRdbResultSet>;
  close?(): void;
}


export interface IRdbResultSet {
  goToFirstRow(): boolean;
  goToNextRow(): boolean;
  getLong(columnIndex: number): number;
  getString(columnIndex: number): string;
  isColumnNull?(columnIndex: number): boolean;
  close?(): void;
}



export interface IRdbStoreFactory {
  getRdbStore(ctx: object, config: IRdbConfig): Promise<IRdbStore>;
}

export interface IRdbConfig {
  name: string;
  securityLevel: number;
  version?: number;
}

class RdbConfigImpl implements IRdbConfig {
  name: string;
  securityLevel: number;
  version: number;
  constructor(name: string, securityLevel: number, version: number = 1) {
    this.name = name;
    this.securityLevel = securityLevel;
    this.version = version;
  }
}

export interface IChatDao {
  insertOrReplace(chat: Chat, ownerId: number): Promise<void>;
  queryAll(ownerId: number): Promise<Chat[]>;
  
  getTotalUnreadSum(ownerId: number): Promise<number>;
  deleteById(id: string): Promise<void>;
  
  deleteAllForOwner(ownerId: number): Promise<void>;
  setTop(chatId: string, ownerId: number, isTop: boolean): Promise<void>;
  setDnd(chatId: string, ownerId: number, isDnd: boolean): Promise<void>;
}


export interface MessageSearchHitEntity {
  chatId: string;
  messageId: number;
  sendTime: number;
  content: string;
}


export interface MessageGlobalTextSearchResult {
  matchCountByChat: Map<string, number>;
  recentMatches: MessageSearchHitEntity[];
}

export interface IMessageDao {
  insertOrReplace(msg: Message, ownerId: number): Promise<void>;
  
  insertOrReplaceBatch(msgs: Message[], ownerId: number): Promise<void>;
  
  getMaxMessageIdForPrivateChats(ownerId: number): Promise<number>;
  
  getMaxMessageIdForGroupChats(ownerId: number): Promise<number>;
  updateStatus(chatId: string, msgId: number, status: number): Promise<void>;
  
  updateReceipt(ownerId: number, messageId: number, readedCount: number, receiptOk: boolean): Promise<void>;
  
  markSelfMessagesReadUpTo(ownerId: number, chatId: string, maxIdInclusive: number): Promise<void>;
  
  queryByChatId(ownerId: number, chatId: string, limit: number, beforeSendTimeExclusive?: number): Promise<Message[]>;
  
  deleteById(ownerId: number, messageId: number): Promise<void>;
  
  deleteByChatId(ownerId: number, chatId: string): Promise<void>;
  
  deleteAllForOwner(ownerId: number): Promise<void>;
  
  searchTextMessagesGlobal(ownerId: number, keywordLower: string, recentLimit: number): Promise<MessageGlobalTextSearchResult>;
  
  queryChatLatestSnapshots(ownerId: number, limit: number): Promise<MessageChatLatestSnapshot[]>;
}


export interface MessageChatLatestSnapshot {
  chatId: string;
  type: number;
  content: string;
  sendTime: number;
}

export interface ChatEntity {
  id: string;
  ownerId: number;
  type: string;
  targetId: number;
  showName: string;
  headImage: string | null;
  lastContent: string | null;
  lastSendTime: number;
  unreadCount: number;
  isDnd: number;
  isTop: number;
  atMe: number;
  atAll: number;
  clearedAt: number;
}

export interface MessageEntity {
  id: number;
  ownerId: number;
  chatId: string;
  tmpId: string | null;
  sendId: number;
  recvId: number | null;
  groupId: number | null;
  type: number;
  content: string;
  sendTime: number;
  status: number;
  selfSend: number;
  receipt: number;
  readedCount: number;
  receiptOk: number;
  senderName: string | null;
  senderAvatar: string | null;
  quoteMessageId?: number;
  atUserIds?: string;
  quoteJson?: string;
}

function chatToEntity(c: Chat, ownerId: number): ChatEntity {
  return {
    id: c.id,
    ownerId,
    type: c.type as string,
    targetId: c.targetId,
    showName: c.showName,
    headImage: c.headImage,
    lastContent: c.lastContent,
    lastSendTime: c.lastSendTime,
    unreadCount: c.unreadCount,
    isDnd: c.isDnd ? 1 : 0,
    isTop: c.isTop ? 1 : 0,
    atMe: c.atMe ? 1 : 0,
    atAll: c.atAll ? 1 : 0,
    clearedAt: c.localClearedAt ?? 0
  };
}

function entityToChat(e: ChatEntity): Chat {
  return {
    id: e.id,
    type: e.type as ChatType,
    targetId: e.targetId,
    showName: e.showName,
    headImage: e.headImage,
    lastContent: e.lastContent,
    lastSendTime: e.lastSendTime,
    unreadCount: e.unreadCount,
    isDnd: e.isDnd === 1,
    isTop: e.isTop === 1,
    atMe: e.atMe === 1,
    atAll: e.atAll === 1,
    localClearedAt: e.clearedAt > 0 ? e.clearedAt : 0
  };
}

function quoteRefToJson(q: QuoteMessageRef | null | undefined): string {
  if (q == null) {
    return '';
  }
  return JSON.stringify({
    id: q.id,
    sendId: q.sendId,
    sendNickName: q.sendNickName ?? null,
    content: q.content,
    type: q.type,
    status: q.status ?? 0
  });
}

function messageToEntity(m: Message, ownerId: number): MessageEntity {
  const qid = m.quoteMessageId != null && m.quoteMessageId > 0 ? m.quoteMessageId : 0;
  const atStr = m.atUserIds != null && m.atUserIds.length > 0 ? JSON.stringify(m.atUserIds) : '';
  const quoteJsonFinal = m.quoteMessage != null ? quoteRefToJson(m.quoteMessage) : '';
  return {
    id: m.id,
    ownerId,
    chatId: m.chatId,
    tmpId: m.tmpId ?? null,
    sendId: m.sendId,
    recvId: m.recvId ?? null,
    groupId: m.groupId ?? null,
    type: m.type,
    content: m.content,
    sendTime: m.sendTime,
    status: m.status,
    selfSend: m.selfSend ? 1 : 0,
    receipt: m.receipt === true ? 1 : 0,
    readedCount: m.readedCount ?? 0,
    receiptOk: m.receiptOk === true ? 1 : 0,
    senderName: m.senderName ?? null,
    senderAvatar: m.senderAvatar ?? null,
    quoteMessageId: qid,
    atUserIds: atStr,
    quoteJson: quoteJsonFinal
  };
}

type JsonValue = string | number | boolean | null;

function parseQuoteJson(s: string): QuoteMessageRef | undefined {
  if (s == null || s.length === 0) {
    return undefined;
  }
  try {
    const o = JSON.parse(s) as Record<string, JsonValue>;
    const id = o['id'] as number;
    if (typeof id !== 'number' || id <= 0) {
      return undefined;
    }
    return {
      id: id,
      sendId: (o['sendId'] as number) ?? 0,
      sendNickName: (o['sendNickName'] as string) ?? null,
      content: (o['content'] as string) ?? '',
      type: (o['type'] as number) ?? 0,
      status: (o['status'] as number) ?? 0
    };
  } catch {
    return undefined;
  }
}

function entityToMessage(e: MessageEntity): Message {
  let atParsed: number[] | null = null;
  const atRaw = e.atUserIds != null ? e.atUserIds : '';
  if (atRaw.length > 0) {
    try {
      atParsed = JSON.parse(atRaw) as number[];
    } catch {
      atParsed = null;
    }
  }
  const qj = e.quoteJson != null ? e.quoteJson : '';
  const qm = parseQuoteJson(qj);
  const qidRaw = e.quoteMessageId != null ? e.quoteMessageId : 0;
  const qid = qidRaw > 0 ? qidRaw : undefined;
  const tmp = (e.tmpId ?? '').trim();
  const recv = (e.recvId ?? 0);
  const gid = (e.groupId ?? 0);
  const senderName = (e.senderName ?? '').trim();
  const senderAvatar = (e.senderAvatar ?? '').trim();
  return {
    id: e.id,
    chatId: e.chatId,
    tmpId: tmp.length > 0 ? tmp : null,
    sendId: e.sendId,
    recvId: recv > 0 ? recv : null,
    groupId: gid > 0 ? gid : null,
    type: e.type,
    content: e.content,
    sendTime: e.sendTime,
    status: e.status,
    selfSend: e.selfSend === 1,
    receipt: e.receipt === 1,
    readedCount: e.readedCount,
    receiptOk: e.receiptOk === 1,
    senderName: senderName.length > 0 ? senderName : null,
    senderAvatar: senderAvatar.length > 0 ? senderAvatar : null,
    quoteMessageId: qid,
    atUserIds: atParsed,
    quoteMessage: qm
  };
}

const CHATS_TABLE = 'chats';
const MESSAGES_TABLE = 'messages';

const CREATE_CHATS = `CREATE TABLE IF NOT EXISTS ${CHATS_TABLE} (
  id TEXT NOT NULL, owner_id INTEGER NOT NULL, type TEXT, target_id INTEGER,
  show_name TEXT, head_image TEXT, last_content TEXT, last_send_time INTEGER,
  unread_count INTEGER, is_dnd INTEGER, is_top INTEGER, at_me INTEGER, at_all INTEGER,
  cleared_at INTEGER DEFAULT 0,
  PRIMARY KEY (id, owner_id))`;

const CREATE_MESSAGES = `CREATE TABLE IF NOT EXISTS ${MESSAGES_TABLE} (
  owner_id INTEGER NOT NULL, id INTEGER NOT NULL, chat_id TEXT, tmp_id TEXT,
  send_id INTEGER, recv_id INTEGER, group_id INTEGER, type INTEGER, content TEXT,
  send_time INTEGER, status INTEGER, self_send INTEGER,
  receipt INTEGER DEFAULT 0, readed_count INTEGER DEFAULT 0, receipt_ok INTEGER DEFAULT 0,
  sender_name TEXT, sender_avatar TEXT,
  quote_message_id INTEGER DEFAULT 0, at_user_ids TEXT DEFAULT '', quote_json TEXT DEFAULT '',
  PRIMARY KEY (owner_id, id))`;

const CREATE_INDEX_MSG_CHAT_TIME = `CREATE INDEX IF NOT EXISTS idx_messages_chat_time ON ${MESSAGES_TABLE}(owner_id, chat_id, send_time)`;

let rdbStore: IRdbStore | null = null;
const memoryChats: Map<string, ChatEntity> = new Map();
const memoryMessages: Map<string, MessageEntity[]> = new Map();

async function runRdb(sql: string, args?: (string | number)[]): Promise<void> {
  if (rdbStore == null) return;
  rdbStore.executeSql(sql, args ?? []);
}

async function runRdbQuery(sql: string, args?: (string | number)[]): Promise<IRdbResultSet | null> {
  if (rdbStore == null) return null;
  if (typeof rdbStore.querySql !== 'function') return null;
  try {
    return await rdbStore.querySql(sql, args ?? []);
  } catch {
    return null;
  }
}

function chatKey(ownerId: number, chatId: string): string {
  return `${ownerId}|${chatId}`;
}


function scanMaxMessageIdForChatIdPrefix(ownerId: number, chatIdPrefix: string): number {
  const keyPrefix = `${ownerId}|${chatIdPrefix}`;
  let max = 0;
  memoryMessages.forEach((list: MessageEntity[], key: string) => {
    if (!key.startsWith(keyPrefix)) {
      return;
    }
    for (let i = 0; i < list.length; i++) {
      const id = list[i].id;
      if (id > max) {
        max = id;
      }
    }
  });
  return max;
}

class BoxImDatabaseImpl {
  private dbContext: object | null = null;
  private rdbFactory: IRdbStoreFactory | null = null;
  private version: number = 1;

  setContext(context: object): void {
    this.dbContext = context;
  }

  setRelationalStore(factory: IRdbStoreFactory): void {
    this.rdbFactory = factory;
  }

  async init(): Promise<void> {
    const ctx = this.dbContext;
    const factory = this.rdbFactory;
    if (ctx != null && factory != null) {
      try {
        const config: IRdbConfig = new RdbConfigImpl('boxim.db', 1, this.version);
        rdbStore = await factory.getRdbStore(ctx, config);
        if (rdbStore != null) {
          rdbStore.executeSql(CREATE_CHATS);
          rdbStore.executeSql(CREATE_MESSAGES);
          rdbStore.executeSql(CREATE_INDEX_MSG_CHAT_TIME);
        }
      } catch (_) {
        rdbStore = null;
      }
    }
  }

  async close(): Promise<void> {
    if (rdbStore != null) {
      if (rdbStore.close) {
        rdbStore.close();
      }
      rdbStore = null;
    }
  }

  chatDao: IChatDao = new ChatDaoImpl();
  messageDao: IMessageDao = new MessageDaoImpl();
}

class ChatDaoImpl implements IChatDao {
  private async loadChatEntity(ownerId: number, chatId: string): Promise<ChatEntity | undefined> {
    const rs = await runRdbQuery(
      `SELECT id, owner_id, type, target_id, show_name, head_image, last_content, last_send_time, unread_count, is_dnd, is_top, at_me, at_all, cleared_at
       FROM ${CHATS_TABLE}
       WHERE owner_id = ? AND id = ?`,
      [ownerId, chatId]
    );
    if (rs != null) {
      try {
        if (rs.goToFirstRow()) {
          return {
            id: rs.getString(0),
            ownerId: rs.getLong(1),
            type: rs.getString(2),
            targetId: rs.getLong(3),
            showName: rs.getString(4),
            headImage: rs.getString(5),
            lastContent: rs.getString(6),
            lastSendTime: rs.getLong(7),
            unreadCount: rs.getLong(8),
            isDnd: rs.getLong(9),
            isTop: rs.getLong(10),
            atMe: rs.getLong(11),
            atAll: rs.getLong(12),
            clearedAt: rs.getLong(13)
          };
        }
      } finally {
        if (rs.close) {
          try {
            rs.close();
          } catch {
          }
        }
      }
    }
    return undefined;
  }
  async insertOrReplace(chat: Chat, ownerId: number): Promise<void> {
    const e = chatToEntity(chat, ownerId);
    memoryChats.set(chatKey(ownerId, chat.id), e);
    if (rdbStore != null) {
      await runRdb(`INSERT OR REPLACE INTO ${CHATS_TABLE} (id, owner_id, type, target_id, show_name, head_image, last_content, last_send_time, unread_count, is_dnd, is_top, at_me, at_all, cleared_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,
        [e.id, e.ownerId, e.type, e.targetId, e.showName, e.headImage ?? '', e.lastContent ?? '', e.lastSendTime, e.unreadCount, e.isDnd, e.isTop, e.atMe, e.atAll, e.clearedAt]);
    }
  }
  async getTotalUnreadSum(ownerId: number): Promise<number> {
    if (rdbStore != null) {
      const rs = await runRdbQuery(
        `SELECT COALESCE(SUM(unread_count), 0) FROM ${CHATS_TABLE} WHERE owner_id = ?`,
        [ownerId]
      );
      if (rs != null) {
        try {
          if (rs.goToFirstRow()) {
            return Number(rs.getLong(0));
          }
        } finally {
          if (rs.close) {
            try {
              rs.close();
            } catch {
            }
          }
        }
      }
    }
    let sum = 0;
    memoryChats.forEach((e: ChatEntity) => {
      if (e.ownerId === ownerId) {
        sum += e.unreadCount;
      }
    });
    return sum;
  }

  async queryAll(ownerId: number): Promise<Chat[]> {
    const rs = await runRdbQuery(
      `SELECT id, owner_id, type, target_id, show_name, head_image, last_content, last_send_time, unread_count, is_dnd, is_top, at_me, at_all, cleared_at
       FROM ${CHATS_TABLE}
       WHERE owner_id = ?
       ORDER BY is_top DESC, last_send_time DESC`,
      [ownerId]
    );
    if (rs != null) {
      const out: Chat[] = [];
      try {
        if (rs.goToFirstRow()) {
          do {
            const e: ChatEntity = {
              id: rs.getString(0),
              ownerId: rs.getLong(1),
              type: rs.getString(2),
              targetId: rs.getLong(3),
              showName: rs.getString(4),
              headImage: rs.getString(5),
              lastContent: rs.getString(6),
              lastSendTime: rs.getLong(7),
              unreadCount: rs.getLong(8),
              isDnd: rs.getLong(9),
              isTop: rs.getLong(10),
              atMe: rs.getLong(11),
              atAll: rs.getLong(12),
              clearedAt: rs.getLong(13)
            };
            memoryChats.set(chatKey(ownerId, e.id), e);
            out.push(entityToChat(e));
          } while (rs.goToNextRow());
        }
      } finally {
        if (rs.close) {
          try {
            rs.close();
          } catch {
          }
        }
      }
      
      const memList = Array.from(memoryChats.values()).filter((x: ChatEntity) => x.ownerId === ownerId);
      const merged = new Map<string, Chat>();
      out.forEach((c: Chat) => merged.set(c.id, c));
      memList.map(entityToChat).forEach((c: Chat) => merged.set(c.id, c));
      const finalList = Array.from(merged.values());
      finalList.sort((a: Chat, b: Chat) => {
        if (a.isTop !== b.isTop) {
          return a.isTop ? -1 : 1;
        }
        return b.lastSendTime - a.lastSendTime;
      });
      return finalList;
    }

    const list = Array.from(memoryChats.values()).filter((e: ChatEntity) => e.ownerId === ownerId);
    list.sort((a: ChatEntity, b: ChatEntity) => b.lastSendTime - a.lastSendTime);
    return list.map(entityToChat);
  }
  async deleteById(id: string): Promise<void> {
    const keys = Array.from(memoryChats.keys());
    for (let i = 0; i < keys.length; i++) {
      const k = keys[i];
      if (k.endsWith(`|${id}`)) {
        memoryChats.delete(k);
      }
    }
    if (rdbStore != null) await runRdb(`DELETE FROM ${CHATS_TABLE} WHERE id = ?`, [id]);
  }
  async deleteAllForOwner(ownerId: number): Promise<void> {
    const ids: string[] = [];
    memoryChats.forEach((e: ChatEntity, id: string) => {
      if (e.ownerId === ownerId) {
        ids.push(id);
      }
    });
    for (let i = 0; i < ids.length; i++) {
      memoryChats.delete(ids[i]);
    }
    if (rdbStore != null) {
      await runRdb(`DELETE FROM ${CHATS_TABLE} WHERE owner_id = ?`, [ownerId]);
    }
  }
  async setTop(chatId: string, ownerId: number, isTop: boolean): Promise<void> {
    const val = isTop ? 1 : 0;
    const k = chatKey(ownerId, chatId);
    let e: ChatEntity | undefined = memoryChats.get(k);
    if (e == null && rdbStore != null) {
      e = await this.loadChatEntity(ownerId, chatId);
      if (e != null) {
        memoryChats.set(k, e);
      }
    }
    if (e != null && e.ownerId === ownerId) {
      e.isTop = val;
    }
    if (rdbStore != null) {
      await runRdb(`UPDATE ${CHATS_TABLE} SET is_top = ? WHERE id = ? AND owner_id = ?`, [val, chatId, ownerId]);
    }
  }
  async setDnd(chatId: string, ownerId: number, isDnd: boolean): Promise<void> {
    const val = isDnd ? 1 : 0;
    const k = chatKey(ownerId, chatId);
    let e: ChatEntity | undefined = memoryChats.get(k);
    if (e == null && rdbStore != null) {
      e = await this.loadChatEntity(ownerId, chatId);
      if (e != null) {
        memoryChats.set(k, e);
      }
    }
    if (e != null && e.ownerId === ownerId) {
      e.isDnd = val;
    }
    if (rdbStore != null) {
      await runRdb(`UPDATE ${CHATS_TABLE} SET is_dnd = ? WHERE id = ? AND owner_id = ?`, [val, chatId, ownerId]);
    }
  }
}

class MessageDaoImpl implements IMessageDao {
  private async yieldOnce(): Promise<void> {
    await new Promise<void>((resolve) => {
      const tid = setTimeout(() => resolve(), 0);
      void tid;
    });
  }

  async insertOrReplace(msg: Message, ownerId: number): Promise<void> {
    const e = messageToEntity(msg, ownerId);
    const k = chatKey(ownerId, msg.chatId);
    let list = memoryMessages.get(k);
    if (list == null) {
      list = [];
      memoryMessages.set(k, list);
    }
    const idx = list.findIndex((m: MessageEntity) => (m.tmpId != null && m.tmpId === msg.tmpId) || m.id === msg.id);
    if (idx >= 0) {
      
      const prev = list[idx];
      const nextQuote = (e.quoteJson ?? '').trim();
      const prevQuote = (prev.quoteJson ?? '').trim();
      if (nextQuote.length === 0 && prevQuote.length > 0) {
        e.quoteJson = prevQuote;
      }
      
      const nextAt = (e.atUserIds ?? '').trim();
      const prevAt = (prev.atUserIds ?? '').trim();
      if (nextAt.length === 0 && prevAt.length > 0) {
        e.atUserIds = prevAt;
      }
      
      if (prev.receipt === 1 && e.receipt === 1) {
        if ((e.readedCount ?? 0) <= 0 && (prev.readedCount ?? 0) > 0) {
          e.readedCount = prev.readedCount;
        }
        if (e.receiptOk !== 1 && prev.receiptOk === 1) {
          e.receiptOk = 1;
        }
      }
      list[idx] = e;
    }
    else list.push(e);
    list.sort((a: MessageEntity, b: MessageEntity) => a.sendTime - b.sendTime);
    if (rdbStore != null) {
      await runRdb(`INSERT OR REPLACE INTO ${MESSAGES_TABLE} (owner_id, id, chat_id, tmp_id, send_id, recv_id, group_id, type, content, send_time, status, self_send, receipt, readed_count, receipt_ok, sender_name, sender_avatar, quote_message_id, at_user_ids, quote_json) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,
        [e.ownerId, e.id, e.chatId, e.tmpId ?? '', e.sendId, e.recvId ?? 0, e.groupId ?? 0, e.type, e.content, e.sendTime, e.status, e.selfSend,
          e.receipt, e.readedCount, e.receiptOk,
          e.senderName ?? '', e.senderAvatar ?? '',
          e.quoteMessageId ?? 0, e.atUserIds ?? '', e.quoteJson ?? '']);
    }
  }

  async getMaxMessageIdForPrivateChats(ownerId: number): Promise<number> {
    if (rdbStore != null) {
      const rs = await runRdbQuery(
        `SELECT COALESCE(MAX(id), 0) FROM ${MESSAGES_TABLE} WHERE owner_id = ? AND chat_id LIKE 'private_%'`,
        [ownerId]
      );
      if (rs != null) {
        try {
          if (rs.goToFirstRow()) {
            return Number(rs.getLong(0));
          }
        } finally {
          if (rs.close) {
            try {
              rs.close();
            } catch {
            }
          }
        }
      }
    }
    return scanMaxMessageIdForChatIdPrefix(ownerId, 'private_');
  }

  async getMaxMessageIdForGroupChats(ownerId: number): Promise<number> {
    if (rdbStore != null) {
      const rs = await runRdbQuery(
        `SELECT COALESCE(MAX(id), 0) FROM ${MESSAGES_TABLE} WHERE owner_id = ? AND chat_id LIKE 'group_%'`,
        [ownerId]
      );
      if (rs != null) {
        try {
          if (rs.goToFirstRow()) {
            return Number(rs.getLong(0));
          }
        } finally {
          if (rs.close) {
            try {
              rs.close();
            } catch {
            }
          }
        }
      }
    }
    return scanMaxMessageIdForChatIdPrefix(ownerId, 'group_');
  }

  async insertOrReplaceBatch(msgs: Message[], ownerId: number): Promise<void> {
    if (msgs.length === 0) return;
    const t0 = Date.now();
    
    
    log('OfflineDb', `batch start ownerId=${ownerId} n=${msgs.length} hasRdb=${rdbStore != null}`);
    
    const byChat: Map<string, MessageEntity[]> = new Map();
    for (let i = 0; i < msgs.length; i++) {
      const m = msgs[i];
      const e = messageToEntity(m, ownerId);
      const k = chatKey(ownerId, m.chatId);
      let arr = byChat.get(k);
      if (!arr) {
        arr = [];
        byChat.set(k, arr);
      }
      arr.push(e);
    }
    byChat.forEach((incoming: MessageEntity[], k: string) => {
      const exist = memoryMessages.get(k) ?? [];
      const merged = new Map<string, MessageEntity>();
      for (let i = 0; i < exist.length; i++) {
        const e = exist[i];
        const mk = (e.tmpId != null && e.tmpId.length > 0) ? `t_${e.tmpId}` : `i_${e.id}`;
        merged.set(mk, e);
      }
      for (let j = 0; j < incoming.length; j++) {
        const e = incoming[j];
        const mk = (e.tmpId != null && e.tmpId.length > 0) ? `t_${e.tmpId}` : `i_${e.id}`;
        
        const old = merged.get(mk);
        if (old != null) {
          const nextQuote = (e.quoteJson ?? '').trim();
          const prevQuote = (old.quoteJson ?? '').trim();
          if (nextQuote.length === 0 && prevQuote.length > 0) {
            e.quoteJson = prevQuote;
          }
          
          const nextAt = (e.atUserIds ?? '').trim();
          const prevAt = (old.atUserIds ?? '').trim();
          if (nextAt.length === 0 && prevAt.length > 0) {
            e.atUserIds = prevAt;
          }
          
          if (old.receipt === 1 && e.receipt === 1) {
            if ((e.readedCount ?? 0) <= 0 && (old.readedCount ?? 0) > 0) {
              e.readedCount = old.readedCount;
            }
            if (e.receiptOk !== 1 && old.receiptOk === 1) {
              e.receiptOk = 1;
            }
          }
        }
        merged.set(mk, e);
      }
      const out = Array.from(merged.values());
      out.sort((a: MessageEntity, b: MessageEntity) => a.sendTime - b.sendTime);
      memoryMessages.set(k, out);
    });

    
    if (rdbStore != null) {
      
      await this.yieldOnce();
      const CHUNK = 40;
      const tWrite0 = Date.now();
      for (let i = 0; i < msgs.length; i++) {
        const e = messageToEntity(msgs[i], ownerId);
        await runRdb(
          `INSERT OR REPLACE INTO ${MESSAGES_TABLE} (owner_id, id, chat_id, tmp_id, send_id, recv_id, group_id, type, content, send_time, status, self_send, receipt, readed_count, receipt_ok, sender_name, sender_avatar, quote_message_id, at_user_ids, quote_json) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,
          [e.ownerId, e.id, e.chatId, e.tmpId ?? '', e.sendId, e.recvId ?? 0, e.groupId ?? 0, e.type, e.content, e.sendTime, e.status, e.selfSend,
            e.receipt, e.readedCount, e.receiptOk,
            e.senderName ?? '', e.senderAvatar ?? '',
            e.quoteMessageId ?? 0, e.atUserIds ?? '', e.quoteJson ?? '']
        );
        if (i > 0 && i % CHUNK === 0) {
          await this.yieldOnce();
        }
        
        if (i > 0 && i % 400 === 0) {
          log('OfflineDb', `batch progress i=${i}/${msgs.length} elapsedMs=${Date.now() - tWrite0}`);
        }
      }
      log('OfflineDb', `batch write done costMs=${Date.now() - tWrite0}`);
    }
    log('OfflineDb', `batch done totalMs=${Date.now() - t0}`);
  }
  async updateStatus(chatId: string, msgId: number, status: number): Promise<void> {
    
    memoryMessages.forEach((list: MessageEntity[], key: string) => {
      if (key.endsWith(`|${chatId}`)) {
        const m = list.find((x: MessageEntity) => x.id === msgId);
        if (m != null) m.status = status;
      }
    });
    if (rdbStore != null) {
      await runRdb(`UPDATE ${MESSAGES_TABLE} SET status = ? WHERE id = ? AND chat_id = ?`, [status, msgId, chatId]);
    }
  }

  async updateReceipt(ownerId: number, messageId: number, readedCount: number, receiptOk: boolean): Promise<void> {
    const okInt = receiptOk ? 1 : 0;
    memoryMessages.forEach((list: MessageEntity[], _key: string) => {
      const m = list.find((x: MessageEntity) => x.ownerId === ownerId && x.id === messageId);
      if (m != null) {
        m.readedCount = readedCount;
        m.receiptOk = okInt;
      }
    });
    if (rdbStore != null) {
      await runRdb(`UPDATE ${MESSAGES_TABLE} SET readed_count = ?, receipt_ok = ? WHERE owner_id = ? AND id = ?`,
        [readedCount, okInt, ownerId, messageId]);
    }
  }

  async markSelfMessagesReadUpTo(ownerId: number, chatId: string, maxIdInclusive: number): Promise<void> {
    const maxId = maxIdInclusive > 0 ? maxIdInclusive : Number.MAX_SAFE_INTEGER;
    const k = chatKey(ownerId, chatId);
    const list = memoryMessages.get(k) ?? [];
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      if (m.ownerId === ownerId && m.chatId === chatId && m.selfSend === 1 && m.id > 0 && m.id <= maxId) {
        m.status = MessageStatus.READED;
      }
    }
    if (rdbStore != null) {
      await runRdb(
        `UPDATE ${MESSAGES_TABLE} SET status = ? WHERE owner_id = ? AND chat_id = ? AND self_send = 1 AND id <= ?`,
        [MessageStatus.READED, ownerId, chatId, maxId]
      );
    }
  }
  async queryByChatId(ownerId: number, chatId: string, limit: number, beforeSendTimeExclusive?: number): Promise<Message[]> {
    const upper = beforeSendTimeExclusive ?? Number.MAX_SAFE_INTEGER;
    const safeStr = (rs: IRdbResultSet, idx: number): string => {
      try {
        if (typeof rs.isColumnNull === 'function' && rs.isColumnNull(idx)) {
          return '';
        }
      } catch {
      }
      try {
        return rs.getString(idx) ?? '';
      } catch {
        return '';
      }
    };
    const rs = await runRdbQuery(
      `SELECT id, owner_id, chat_id, tmp_id, send_id, recv_id, group_id, type, content, send_time, status, self_send, receipt, readed_count, receipt_ok, sender_name, sender_avatar, quote_message_id, at_user_ids, quote_json
       FROM ${MESSAGES_TABLE}
       WHERE owner_id = ? AND chat_id = ? AND send_time < ?
       ORDER BY send_time DESC
       LIMIT ?`,
      [ownerId, chatId, upper, limit]
    );
    const k = chatKey(ownerId, chatId);
    if (rs != null) {
      const outEntities: MessageEntity[] = [];
      try {
        if (rs.goToFirstRow()) {
          do {
            const e: MessageEntity = {
              id: rs.getLong(0),
              ownerId: rs.getLong(1),
              chatId: safeStr(rs, 2),
              tmpId: safeStr(rs, 3),
              sendId: rs.getLong(4),
              recvId: rs.getLong(5),
              groupId: rs.getLong(6),
              type: rs.getLong(7),
              content: safeStr(rs, 8),
              sendTime: rs.getLong(9),
              status: rs.getLong(10),
              selfSend: rs.getLong(11),
              receipt: rs.getLong(12),
              readedCount: rs.getLong(13),
              receiptOk: rs.getLong(14),
              senderName: safeStr(rs, 15),
              senderAvatar: safeStr(rs, 16),
              quoteMessageId: rs.getLong(17),
              atUserIds: safeStr(rs, 18),
              quoteJson: safeStr(rs, 19)
            };
            outEntities.push(e);
          } while (rs.goToNextRow());
        }
      } finally {
        if (rs.close) {
          try {
            rs.close();
          } catch {
          }
        }
      }
      
      const merged = new Map<string, MessageEntity>();
      const mem = memoryMessages.get(k) ?? [];
      mem.forEach((e: MessageEntity) => {
        if (e.ownerId === ownerId && e.chatId === chatId) {
          const mk = (e.tmpId != null && e.tmpId.length > 0) ? `t_${e.tmpId}` : `i_${e.id}`;
          merged.set(mk, e);
        }
      });
      outEntities.forEach((e: MessageEntity) => {
        const mk = (e.tmpId != null && e.tmpId.length > 0) ? `t_${e.tmpId}` : `i_${e.id}`;
        merged.set(mk, e);
      });
      const finalEntities = Array.from(merged.values()).filter((e: MessageEntity) => e.sendTime < upper);
      finalEntities.sort((a: MessageEntity, b: MessageEntity) => a.sendTime - b.sendTime);
      memoryMessages.set(k, finalEntities);
      
      const outMsgs = outEntities.slice().sort((a: MessageEntity, b: MessageEntity) => a.sendTime - b.sendTime);
      return outMsgs.map(entityToMessage);
    }

    const list = (memoryMessages.get(k) ?? []).filter((e: MessageEntity) =>
      e.ownerId === ownerId && e.sendTime < upper);
    const sorted = list.slice().sort((a: MessageEntity, b: MessageEntity) => b.sendTime - a.sendTime);
    return sorted.slice(0, limit).reverse().map(entityToMessage);
  }

  async deleteById(ownerId: number, messageId: number): Promise<void> {
    
    const keys = Array.from(memoryMessages.keys());
    for (let i = 0; i < keys.length; i++) {
      const k = keys[i];
      if (!k.startsWith(`${ownerId}|`)) continue;
      const list = memoryMessages.get(k);
      if (!list) continue;
      const next = list.filter((e: MessageEntity) => e.id !== messageId);
      if (next.length !== list.length) {
        memoryMessages.set(k, next);
      }
    }
    if (rdbStore != null) {
      await runRdb(`DELETE FROM ${MESSAGES_TABLE} WHERE owner_id = ? AND id = ?`, [ownerId, messageId]);
    }
  }
  async deleteAllForOwner(ownerId: number): Promise<void> {
    const keys = Array.from(memoryMessages.keys());
    for (let i = 0; i < keys.length; i++) {
      const chatId = keys[i];
      const list = memoryMessages.get(chatId) ?? [];
      const kept = list.filter((e: MessageEntity) => e.ownerId !== ownerId);
      if (kept.length === 0) {
        memoryMessages.delete(chatId);
      } else {
        memoryMessages.set(chatId, kept);
      }
    }
    if (rdbStore != null) {
      await runRdb(`DELETE FROM ${MESSAGES_TABLE} WHERE owner_id = ?`, [ownerId]);
    }
  }

  async deleteByChatId(ownerId: number, chatId: string): Promise<void> {
    const k = chatKey(ownerId, chatId);
    const list = memoryMessages.get(k) ?? [];
    const kept = list.filter((e: MessageEntity) => e.ownerId !== ownerId || e.chatId !== chatId);
    if (kept.length === 0) {
      memoryMessages.delete(k);
    } else {
      memoryMessages.set(k, kept);
    }
    if (rdbStore != null) {
      await runRdb(`DELETE FROM ${MESSAGES_TABLE} WHERE owner_id = ? AND chat_id = ?`, [ownerId, chatId]);
    }
  }

  async searchTextMessagesGlobal(ownerId: number, keywordLower: string, recentLimit: number): Promise<MessageGlobalTextSearchResult> {
    const emptyCounts = new Map<string, number>();
    if (keywordLower.length === 0 || recentLimit <= 0) {
      return { matchCountByChat: emptyCounts, recentMatches: [] };
    }
    const allHits: MessageSearchHitEntity[] = [];
    const matchCountByChat = new Map<string, number>();
    memoryMessages.forEach((list: MessageEntity[]) => {
      for (let i = 0; i < list.length; i++) {
        const e = list[i];
        if (e.ownerId !== ownerId) {
          continue;
        }
        if (e.type !== MessageType.TEXT) {
          continue;
        }
        if (e.status === MessageStatus.RECALL) {
          continue;
        }
        const c = e.content ?? '';
        if (c.toLowerCase().indexOf(keywordLower) < 0) {
          continue;
        }
        const cid = e.chatId;
        matchCountByChat.set(cid, (matchCountByChat.get(cid) ?? 0) + 1);
        allHits.push({
          chatId: cid,
          messageId: e.id,
          sendTime: e.sendTime,
          content: c
        });
      }
    });
    allHits.sort((a: MessageSearchHitEntity, b: MessageSearchHitEntity) => b.sendTime - a.sendTime);
    const recentMatches = allHits.slice(0, recentLimit);
    return { matchCountByChat, recentMatches };
  }

  async queryChatLatestSnapshots(ownerId: number, limit: number): Promise<MessageChatLatestSnapshot[]> {
    if (limit <= 0) {
      return [];
    }
    
    if (rdbStore != null) {
      const rs = await runRdbQuery(
        `SELECT m.chat_id, m.type, m.content, m.send_time
         FROM ${MESSAGES_TABLE} m
         INNER JOIN (
           SELECT chat_id, MAX(send_time) AS max_send_time
           FROM ${MESSAGES_TABLE}
           WHERE owner_id = ?
           GROUP BY chat_id
         ) t ON m.chat_id = t.chat_id AND m.send_time = t.max_send_time
         WHERE m.owner_id = ?
         ORDER BY m.send_time DESC
         LIMIT ?`,
        [ownerId, ownerId, limit]
      );
      if (rs != null) {
        const out: MessageChatLatestSnapshot[] = [];
        try {
          if (rs.goToFirstRow()) {
            do {
              out.push({
                chatId: rs.getString(0),
                type: rs.getLong(1),
                content: rs.getString(2),
                sendTime: rs.getLong(3)
              } as MessageChatLatestSnapshot);
            } while (rs.goToNextRow());
          }
        } finally {
          if (rs.close) {
            try { rs.close(); } catch { }
          }
        }
        return out;
      }
    }

    
    const byChat: Map<string, MessageChatLatestSnapshot> = new Map();
    memoryMessages.forEach((list: MessageEntity[], key: string) => {
      if (!key.startsWith(`${ownerId}|`)) return;
      for (let i = 0; i < list.length; i++) {
        const e = list[i];
        if (e.ownerId !== ownerId) continue;
        const prev = byChat.get(e.chatId);
        if (prev == null || e.sendTime > prev.sendTime) {
          byChat.set(e.chatId, { chatId: e.chatId, type: e.type, content: e.content, sendTime: e.sendTime } as MessageChatLatestSnapshot);
        }
      }
    });
    const merged = Array.from(byChat.values());
    merged.sort((a, b) => b.sendTime - a.sendTime);
    return merged.slice(0, limit);
  }
}

export const BoxImDatabase = new BoxImDatabaseImpl();
