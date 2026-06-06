/**
 /**
  /**
   /**
    /**
     /**
      * 转成本地化文案
      * 用于 TIP_TEXT 气泡、会话列表预览、消息搜索、合并转发标题等所有「系统消息文案」展示
      * 业务约定
      * - 服务端下发 `{"key":"tip.group.invite","params":["A","B"]}` 这种 JSON
      * - 占位符顺序与服务端约定保持一致；`#{昵称:userId}` 与当前用户 id 一致时替换为「你」
      */
const KEY_TO_I18N: Record<string, string> = {
  // ===== 群相关 =====
  'tip.group.disband': 'chat.systemTip.group.disband',
  'tip.group.quit': 'chat.systemTip.group.quit',
  'tip.group.remove': 'chat.systemTip.group.remove',
  'tip.group.invite': 'chat.systemTip.group.invite',
  'tip.group.joinByCard': 'chat.systemTip.group.joinByCard',
  'tip.group.joinByQr': 'chat.systemTip.group.joinByQr',
  'tip.group.topMessage': 'chat.systemTip.group.topMessage',
  'tip.group.mutedAll': 'chat.systemTip.group.mutedAll',
  'tip.group.unmutedAll': 'chat.systemTip.group.unmutedAll',
  'tip.group.memberMuted': 'chat.systemTip.group.memberMuted',
  'tip.group.memberUnmuted': 'chat.systemTip.group.memberUnmuted',
  'tip.group.addManager': 'chat.systemTip.group.addManager',
  'tip.group.removeManager': 'chat.systemTip.group.removeManager',
  'tip.group.rtcStart': 'chat.systemTip.group.rtcStart',
  'tip.group.rtcEnd': 'chat.systemTip.group.rtcEnd',
  'tip.group.banned': 'chat.systemTip.group.banned',
  'tip.group.unbanned': 'chat.systemTip.group.unbanned',
  'tip.group.userBanned': 'chat.systemTip.group.userBanned',
  // ===== 好友相关 =====
  'tip.friend.becameFriend': 'chat.systemTip.friend.becameFriend',
  'tip.friend.relationRemoved': 'chat.systemTip.friend.relationRemoved',
  // ===== 撤回相关 =====
  'tip.recall.quote': 'chat.systemTip.recall.quote',
  'tip.recall.self': 'chat.systemTip.recall.self',
  'tip.recall.byOther': 'chat.systemTip.recall.byOther',
  'tip.recall.privateSelf': 'chat.systemTip.recall.privateSelf',
  'tip.recall.privateOther': 'chat.systemTip.recall.privateOther',
  // ===== 合并转发 =====
  'merge.title.chatHistory': 'chat.systemTip.merge.chatHistory',
  'merge.title.groupChatHistory': 'chat.systemTip.merge.groupChatHistory',
  'merge.title.privateChatHistory': 'chat.systemTip.merge.privateChatHistory',
  // ===== RTC 动作摘要 =====
  'act.rtc.notConnected': 'chat.systemTip.act.rtcNotConnected',
  'act.rtc.rejected': 'chat.systemTip.act.rtcRejected',
  'act.rtc.cancelled': 'chat.systemTip.act.rtcCancelled',
  'act.rtc.duration': 'chat.systemTip.act.rtcDuration',
};

function paramsToArgs(params: unknown): string[] {
  if (!Array.isArray(params)) return [];
  return params.map(v => {
    if (v == null) return '';
    if (typeof v === 'string') return v;
    if (typeof v === 'number') return String(v);
    return String(v);
  });
}

function applyOrderedPlaceholders(template: string, args: string[]): string {
  if (args.length === 0) return template;
  let i = 0;
  let result = template.replace(/%(\d+)\$s/g, (_m, n) => {
    const idx = parseInt(n, 10) - 1;
    return args[idx] ?? '';
  });
  result = result.replace(/\{\{(\d+)\}\}/g, (_m, n) => args[parseInt(n, 10)] ?? '');
  // 没有显式索引时按出现顺序消费 args
  result = result.replace(/\{\{\}\}/g, () => args[i++] ?? '');
  return result;
}

function replaceUserPlaceholders(text: string, currentUserId: number | null | undefined): string {
  if (!currentUserId || currentUserId === 0) return text;
  const selfPattern = new RegExp(`#\\{([^:#]+):${currentUserId}\\}`, 'g');
  const you = i18n.t('chat.systemTip.you');
  return text.replace(selfPattern, () => you);
}

export function formatKeyedSystemMessage(
  raw: string | null | undefined,
  currentUserId: number | null | undefined = null,
): string {
  if (!raw) return '';
  const trimmed = raw.trim();
  if (!trimmed.startsWith('{')) {
    return sanitizeSystemTip(raw);
  }
  try {
    const obj = JSON.parse(trimmed) as { key?: unknown; params?: unknown };
    const key = typeof obj.key === 'string' ? obj.key : '';
    if (!key) return sanitizeSystemTip(raw);
    const i18nKey = KEY_TO_I18N[key];
    if (!i18nKey) return sanitizeSystemTip(raw);
    const args = paramsToArgs(obj.params);
    // 先用 i18next 取模板，再做 Android 风格的 %1$s 占位符替换
    const template = i18n.t(i18nKey, { defaultValue: '' }) as string;
    if (!template) return sanitizeSystemTip(raw);
    const filled = applyOrderedPlaceholders(template, args);
    return sanitizeSystemTip(replaceUserPlaceholders(filled, currentUserId));
  } catch {
    return sanitizeSystemTip(raw);
  }
}

export function formatMergeForwardTitle( */  raw: string | null | undefined,
  currentUserId: number | null | undefined = null,
): string {
  return formatKeyedSystemMessage(raw ?? '', currentUserId);
}
