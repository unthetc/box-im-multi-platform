/**
 /**
  /**
   /**
    /**
     /**
      * - 会话表只存摘要，消息表独立存储，按 chatId 分页查询
      * - 使用 react-native-quick-sqlite，按用户分库
      */
const DB_NAME_PREFIX = 'boxim_chat_';
const DEFAULT_PAGE_SIZE = 50;
const MAX_MESSAGES_PER_CHAT_PERSISTED = 500;

let currentDb: ReturnType<typeof open> | null = null;
let currentUserId: number | null = null;

function dbName(userId: number): string {
  return `${DB_NAME_PREFIX}${userId}.db`;
}

function getDb(userId: number) {
  if (currentUserId !== userId || !currentDb) {
    currentDb?.close();
    currentDb = open({ name: dbName(userId) });
    currentUserId = userId;
  }
  return currentDb;
}

const INIT_SQL = `
CREATE TABLE IF NOT EXISTS chats (
  id TEXT PRIMARY KEY NOT NULL,
  data TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS messages (
  chat_id TEXT NOT NULL,
  msg_key TEXT NOT NULL,
  send_time INTEGER NOT NULL,
  data TEXT NOT NULL,
  PRIMARY KEY (chat_id, msg_key)
);
CREATE INDEX IF NOT EXISTS idx_messages_chat_time ON messages(chat_id, send_time);
CREATE TABLE IF NOT EXISTS meta (
  k TEXT PRIMARY KEY NOT NULL,
  v TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS drafts (
  chat_id TEXT PRIMARY KEY NOT NULL,
  text TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS favorites (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  chat_id TEXT NOT NULL,
  message_id INTEGER,
  message_type INTEGER NOT NULL,
  preview TEXT NOT NULL,
  payload TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_favorites_created_at ON favorites(created_at DESC);
`;

export interface ChatDbPayload {
  chats: Chat[];
  privateMsgMaxId: number;
  groupMsgMaxId: number;
  systemMsgSeqNo: number;
}

function messageKey(m: Message, index: number): string {
  if (m.id != null && m.id > 0) return `id_${m.id}`;
  if (m.tmpId) return `tmp_${m.tmpId}`;
  if (m.seqNo != null) return `seq_${m.seqNo}`;
  return `t_${m.sendTime}_${index}`;
}

  const statements = INIT_SQL.trim().split(';').filter(Boolean);
  for (const sql of statements) {
    await db.executeAsync(sql);
  }
  await ensureFavoriteUniqueIndex(db);
}

  const chatsResult = await db.executeAsync('SELECT id, data FROM chats');
  const chats: Chat[] = [];
  const rows = chatsResult.rows?._array ?? [];

  for (const row of rows) {
    try {
      const c = JSON.parse(row.data as string) as Chat;
      const hasLegacyMessages = Array.isArray(c.messages) && c.messages.length > 0;
      if (hasLegacyMessages) {
        await insertMessages(userId, c.id, c.messages ?? []);
      }
      const summary: Chat = { ...c, messages: [] };
      chats.push(summary);
    } catch {
      // skip invalid row
    }
  }

  const metaResult = await db.executeAsync('SELECT k, v FROM meta');
  const metaRows = metaResult.rows?._array ?? [];
  let privateMsgMaxId = 0;
  let groupMsgMaxId = 0;
  let systemMsgSeqNo = 0;
  for (const row of metaRows) {
    const k = row.k as string;
    const v = parseInt(String(row.v), 10) || 0;
    if (k === 'privateMsgMaxId') privateMsgMaxId = v;
    else if (k === 'groupMsgMaxId') groupMsgMaxId = v;
    else if (k === 'systemMsgSeqNo') systemMsgSeqNo = v;
  }

  return {
    chats,
    privateMsgMaxId,
    groupMsgMaxId,
    systemMsgSeqNo,
  };
}

      const row = { ...c, messages: [] };
      await tx.executeAsync(
        'INSERT INTO chats (id, data) VALUES (?, ?)',
        [c.id, JSON.stringify(row)]
      );
    }

    await tx.executeAsync('INSERT INTO meta (k, v) VALUES (?, ?)', ['privateMsgMaxId', String(payload.privateMsgMaxId)]);
    await tx.executeAsync('INSERT INTO meta (k, v) VALUES (?, ?)', ['groupMsgMaxId', String(payload.groupMsgMaxId)]);
    await tx.executeAsync('INSERT INTO meta (k, v) VALUES (?, ?)', ['systemMsgSeqNo', String(payload.systemMsgSeqNo)]);
    tx.commit();
  });
}

  const db = getDb(userId);
  await init(userId);
  const result = await db.executeAsync(
    'SELECT data FROM messages WHERE chat_id = ? ORDER BY send_time ASC LIMIT ? OFFSET ?',
    [chatId, limit, offset]
  );
  const rows = result.rows?._array ?? [];
  const messages: Message[] = [];
  for (const row of rows) {
    try {
      const m = JSON.parse(row.data as string) as Message;
      const fixed = m.status === MESSAGE_STATUS.SENDING ? { ...m, status: MESSAGE_STATUS.FAILED } : m;
      messages.push(fixed);
    } catch {
      // skip invalid row
    }
  }
  return messages;
}

  const db = getDb(userId);
  await init(userId);
  const result = await db.executeAsync(
    'SELECT data FROM messages WHERE chat_id = ? ORDER BY send_time DESC LIMIT ?',
    [chatId, limit]
  );
  const rows = result.rows?._array ?? [];
  const messages: Message[] = [];
  for (const row of rows) {
    try {
      const m = JSON.parse(row.data as string) as Message;
      const fixed = m.status === MESSAGE_STATUS.SENDING ? { ...m, status: MESSAGE_STATUS.FAILED } : m;
      messages.push(fixed);
    } catch {
      // skip invalid row
    }
  }
  messages.reverse();
  return messages;
}

  const db = getDb(userId);
  await init(userId);
  const msgKey = `id_${messageId}`;
  const result = await db.executeAsync(
    'SELECT data FROM messages WHERE chat_id = ? AND msg_key = ?',
    [chatId, msgKey]
  );
  const rows = result.rows?._array ?? [];
  if (rows.length === 0) return null;
  try {
    const m = JSON.parse(rows[0].data as string) as Message;
    return m.status === MESSAGE_STATUS.SENDING ? { ...m, status: MESSAGE_STATUS.FAILED } : m;
  } catch {
    return null;
  }
}

const DEFAULT_AROUND_HALF = 25;

  const target = await getMessageById(userId, chatId, messageId);
  if (!target || target.sendTime == null) {
    return getMessages(userId, chatId, (limitHalf * 2) + 1, 0);
  }
  const db = getDb(userId);
  await init(userId);
  const targetTime = target.sendTime;
  const limit = limitHalf + 1;

  const [beforeResult, afterResult] = await Promise.all([
    db.executeAsync(
      'SELECT data FROM messages WHERE chat_id = ? AND send_time <= ? ORDER BY send_time DESC LIMIT ?',
      [chatId, targetTime, limit]
    ),
    db.executeAsync(
      'SELECT data FROM messages WHERE chat_id = ? AND send_time > ? ORDER BY send_time ASC LIMIT ?',
      [chatId, targetTime, limitHalf]
    ),
  ]);

  const parse = (row: { data: string }): Message | null => {
    try {
      const m = JSON.parse(row.data as string) as Message;
      return m.status === MESSAGE_STATUS.SENDING ? { ...m, status: MESSAGE_STATUS.FAILED } : m;
    } catch {
      return null;
    }
  };

  const beforeRows = (beforeResult.rows?._array ?? []) as { data: string }[];
  const afterRows = (afterResult.rows?._array ?? []) as { data: string }[];
  const beforeList = beforeRows.map(parse).filter((m): m is Message => m != null).reverse();
  const afterList = afterRows.map(parse).filter((m): m is Message => m != null);
  const merged = [...beforeList, ...afterList];
  merged.sort((a, b) => (a.sendTime ?? 0) - (b.sendTime ?? 0));
  return merged;
}

  const db = getDb(userId);
  await init(userId);
  const result = await db.executeAsync(
    'SELECT data FROM messages WHERE chat_id = ? AND send_time < ? ORDER BY send_time DESC LIMIT ?',
    [chatId, beforeTime, limit]
  );
  const rows = result.rows?._array ?? [];
  const messages: Message[] = [];
  for (const row of rows) {
    try {
      const m = JSON.parse(row.data as string) as Message;
      const fixed = m.status === MESSAGE_STATUS.SENDING ? { ...m, status: MESSAGE_STATUS.FAILED } : m;
      messages.push(fixed);
    } catch {
      // skip
    }
  }
  messages.reverse();
  return messages;
}

  const db = getDb(userId);
  await init(userId);

  await db.transaction(async (tx) => {
    for (let i = 0; i < messages.length; i++) {
      const m = messages[i];
      const key = messageKey(m, i);
      await tx.executeAsync(
        'INSERT OR REPLACE INTO messages (chat_id, msg_key, send_time, data) VALUES (?, ?, ?, ?)',
        [chatId, key, m.sendTime, JSON.stringify(m)]
      );
    }
    tx.commit();
  });

  await trimMessagesIfNeeded(userId, chatId);
}

  const db = getDb(userId);
  await init(userId);
  const rowResult = await db.executeAsync(
    'SELECT data FROM messages WHERE chat_id = ? AND msg_key = ?',
    [chatId, msgKey]
  );
  const rows = rowResult.rows?._array ?? [];
  if (rows.length === 0) return;
  const current = JSON.parse(rows[0].data as string) as Message;
  const updated: Message = {
    ...current,
    ...changes,
    status:
      normalizeMessageStatusTransition(current.status, changes.status) ??
      current.status,
  };
  const nextMsgKey = getMessageKey(updated);
  if (nextMsgKey !== msgKey) {
    await db.executeAsync(
      'DELETE FROM messages WHERE chat_id = ? AND msg_key = ?',
      [chatId, nextMsgKey]
    );
    await db.executeAsync(
      'UPDATE messages SET msg_key = ?, data = ?, send_time = ? WHERE chat_id = ? AND msg_key = ?',
      [nextMsgKey, JSON.stringify(updated), updated.sendTime, chatId, msgKey]
    );
    return;
  }
  await db.executeAsync(
    'UPDATE messages SET data = ?, send_time = ? WHERE chat_id = ? AND msg_key = ?',
    [JSON.stringify(updated), updated.sendTime, chatId, msgKey]
  );
}

  const db = getDb(userId);
  await init(userId);
  const msgKey =
    typeof idOrTmpId === 'number' ? `id_${idOrTmpId}` : `tmp_${idOrTmpId}`;
  await db.executeAsync(
    'DELETE FROM messages WHERE chat_id = ? AND msg_key = ?',
    [chatId, msgKey]
  );
}

async function trimMessagesIfNeeded(userId: number, chatId: string): Promise<void> {
  const db = getDb(userId);
  const countResult = await db.executeAsync(
    'SELECT COUNT(*) as cnt FROM messages WHERE chat_id = ?',
    [chatId]
  );
  const cnt = (countResult.rows?._array?.[0] as { cnt: number })?.cnt ?? 0;
  if (cnt <= MAX_MESSAGES_PER_CHAT_PERSISTED) return;
  const toDelete = cnt - MAX_MESSAGES_PER_CHAT_PERSISTED;
  await db.executeAsync(
    'DELETE FROM messages WHERE rowid IN (SELECT rowid FROM messages WHERE chat_id = ? ORDER BY send_time ASC LIMIT ?)',
    [chatId, toDelete]
  );
}

  const db = getDb(userId);
  await init(userId);
  const now = Date.now();
  await db.executeAsync(
    'INSERT OR REPLACE INTO drafts (chat_id, text, updated_at) VALUES (?, ?, ?)',
    [chatId, text, now],
  );
}

export async function deleteDraft(userId: number, chatId: string): Promise<void> {
  const db = getDb(userId);
  await init(userId);
  await db.executeAsync('DELETE FROM drafts WHERE chat_id = ?', [chatId]);
}

export async function getDraft(userId: number, chatId: string): Promise<string | null> {
  const db = getDb(userId);
  await init(userId);
  const r = await db.executeAsync('SELECT text FROM drafts WHERE chat_id = ?', [chatId]);
  const rows = r.rows?._array ?? [];
  if (rows.length === 0) return null;
  const text = rows[0].text as string;
  return text ?? null;
}

  const r = await db.executeAsync('SELECT chat_id, text FROM drafts');
  const rows = r.rows?._array ?? [];
  const map: Record<string, string> = {};
  for (const row of rows) {
    map[row.chat_id as string] = row.text as string;
  }
  return map;
}

export async function addFavorite(
  userId: number,
  favorite: {
    chatId: string;
    messageId?: number;
    messageType: number;
    preview: string;
    payload: FavoriteMessageSnapshot;
  },
): Promise<'inserted' | 'duplicate'> {
  const db = getDb(userId);
  await init(userId);
  const mid = favorite.messageId;
  if (mid != null && Number(mid) > 0) {
    const dup = await db.executeAsync(
      'SELECT id FROM favorites WHERE chat_id = ? AND message_id = ? LIMIT 1',
      [favorite.chatId, mid],
    );
    if ((dup.rows?._array?.length ?? 0) > 0) {
      return 'duplicate';
    }
  }
  try {
    await db.executeAsync(
      'INSERT INTO favorites (chat_id, message_id, message_type, preview, payload, created_at) VALUES (?, ?, ?, ?, ?, ?)',
      [
        favorite.chatId,
        favorite.messageId ?? null,
        favorite.messageType,
        favorite.preview,
        JSON.stringify(favorite.payload),
        Date.now(),
      ],
    );
    return 'inserted';
  } catch {
    return 'duplicate';
  }
}

function mapFavoriteRow(row: Record<string, unknown>): FavoriteItem {
  return {
    id: Number(row.id),
    chatId: String(row.chat_id),
    messageId: row.message_id == null ? undefined : Number(row.message_id),
    messageType: Number(row.message_type),
    preview: String(row.preview ?? ''),
    payload: String(row.payload ?? '{}'),
    createdAt: Number(row.created_at ?? 0),
  };
}

export async function countFavorites(
  userId: number,
  keyword?: string,
): Promise<number> {
  const db = getDb(userId);
  await init(userId);
  const kw = sanitizeFavoriteSearchKeyword(keyword ?? '');
  const result = kw
    ? await db.executeAsync(
        'SELECT COUNT(*) as cnt FROM favorites WHERE preview LIKE ? COLLATE NOCASE',
        [`%${kw}%`],
      )
    : await db.executeAsync('SELECT COUNT(*) as cnt FROM favorites');
  const row = result.rows?._array?.[0] as { cnt?: number } | undefined;
  return Number(row?.cnt ?? 0);
}

export async function getFavorites(
  userId: number,
  limit: number = 100,
  offset: number = 0,
  keyword?: string,
): Promise<FavoriteItem[]> {
  const db = getDb(userId);
  await init(userId);
  const kw = sanitizeFavoriteSearchKeyword(keyword ?? '');
  const result = kw
    ? await db.executeAsync(
        'SELECT id, chat_id, message_id, message_type, preview, payload, created_at FROM favorites WHERE preview LIKE ? COLLATE NOCASE ORDER BY created_at DESC LIMIT ? OFFSET ?',
        [`%${kw}%`, limit, offset],
      )
    : await db.executeAsync(
        'SELECT id, chat_id, message_id, message_type, preview, payload, created_at FROM favorites ORDER BY created_at DESC LIMIT ? OFFSET ?',
        [limit, offset],
      );
  const rows = result.rows?._array ?? [];
  return rows.map(row => mapFavoriteRow(row as Record<string, unknown>));
}

  const db = getDb(userId);
  await init(userId);
  const result = await db.executeAsync(
    'SELECT id FROM favorites WHERE chat_id = ? AND message_id = ? LIMIT 1',
    [chatId, messageId],
  );
  const row = result.rows?._array?.[0] as { id?: number } | undefined;
  return row?.id != null ? Number(row.id) : null;
}

export async function getFavoriteById(
  userId: number,
  id: number,
): Promise<FavoriteItem | null> {
  const db = getDb(userId);
  await init(userId);
  const result = await db.executeAsync(
    'SELECT id, chat_id, message_id, message_type, preview, payload, created_at FROM favorites WHERE id = ?',
    [id],
  );
  const row = result.rows?._array?.[0];
  if (!row) return null;
  return mapFavoriteRow(row as Record<string, unknown>);
}

export async function removeFavorite(userId: number, id: number): Promise<void> {
  const db = getDb(userId);
  await init(userId);
  await db.executeAsync('DELETE FROM favorites WHERE id = ?', [id]);
}

export async function wipeUserDatabase(userId: number): Promise<void> {
  const db = getDb(userId);
  await init(userId);
  await db.executeAsync('DELETE FROM messages');
  await db.executeAsync('DELETE FROM chats');
  await db.executeAsync('DELETE FROM drafts');
  await db.executeAsync('DELETE FROM favorites');
  await db.executeAsync('DELETE FROM meta');
}
