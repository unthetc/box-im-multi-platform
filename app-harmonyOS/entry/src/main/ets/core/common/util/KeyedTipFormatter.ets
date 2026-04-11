type JsonValue = string | number | boolean | null;

export interface IResourceManager {
  getStringSync(resId: number): string;
}

interface IKeyedMessage {
  key?: string;
  params?: JsonValue[];
}


function keyToResId(key: string): number {
  switch (key) {
    case 'tip.group.disband':
      return $r('app.string.i18n_tip_group_disband').id;
    case 'tip.group.quit':
      return $r('app.string.i18n_tip_group_quit').id;
    case 'tip.group.remove':
      return $r('app.string.i18n_tip_group_remove').id;
    case 'tip.group.invite':
      return $r('app.string.i18n_tip_group_invite').id;
    case 'tip.group.joinByCard':
      return $r('app.string.i18n_tip_group_join_by_card').id;
    case 'tip.group.joinByQr':
      return $r('app.string.i18n_tip_group_join_by_qr').id;
    case 'tip.group.topMessage':
      return $r('app.string.i18n_tip_group_top_message').id;
    case 'tip.group.mutedAll':
      return $r('app.string.i18n_tip_group_muted_all').id;
    case 'tip.group.unmutedAll':
      return $r('app.string.i18n_tip_group_unmuted_all').id;
    case 'tip.group.memberMuted':
      return $r('app.string.i18n_tip_group_member_muted').id;
    case 'tip.group.memberUnmuted':
      return $r('app.string.i18n_tip_group_member_unmuted').id;
    case 'tip.group.addManager':
      return $r('app.string.i18n_tip_group_add_manager').id;
    case 'tip.group.removeManager':
      return $r('app.string.i18n_tip_group_remove_manager').id;
    case 'tip.group.rtcStart':
      return $r('app.string.i18n_tip_group_rtc_start').id;
    case 'tip.group.rtcEnd':
      return $r('app.string.i18n_tip_group_rtc_end').id;
    case 'tip.group.banned':
      return $r('app.string.i18n_tip_group_banned').id;
    case 'tip.group.unbanned':
      return $r('app.string.i18n_tip_group_unbanned').id;
    case 'tip.group.userBanned':
      return $r('app.string.i18n_tip_group_user_banned').id;
    case 'tip.friend.becameFriend':
      return $r('app.string.i18n_tip_friend_became_friend').id;
    case 'tip.friend.relationRemoved':
      return $r('app.string.i18n_tip_friend_relation_removed').id;
    case 'tip.recall.quote':
      return $r('app.string.i18n_tip_recall_quote').id;
    case 'tip.recall.self':
      return $r('app.string.i18n_tip_recall_self').id;
    case 'tip.recall.byOther':
      return $r('app.string.i18n_tip_recall_by_other').id;
    case 'tip.recall.privateSelf':
      return $r('app.string.i18n_tip_recall_private_self').id;
    case 'tip.recall.privateOther':
      return $r('app.string.i18n_tip_recall_private_other').id;
    case 'merge.title.chatHistory':
      return $r('app.string.i18n_merge_title_chat_history').id;
    case 'merge.title.groupChatHistory':
      return $r('app.string.i18n_merge_title_group_chat_history').id;
    case 'merge.title.privateChatHistory':
      return $r('app.string.i18n_merge_title_private_chat_history').id;
    case 'act.rtc.notConnected':
      return $r('app.string.i18n_act_rtc_not_connected').id;
    case 'act.rtc.rejected':
      return $r('app.string.i18n_act_rtc_rejected').id;
    case 'act.rtc.cancelled':
      return $r('app.string.i18n_act_rtc_cancelled').id;
    case 'act.rtc.duration':
      return $r('app.string.i18n_act_rtc_duration').id;
    default:
      return -1;
  }
}

function paramsToStrings(params: JsonValue[] | undefined): string[] {
  if (params == null || !Array.isArray(params) || params.length === 0) {
    return [];
  }
  const out: string[] = [];
  for (let i = 0; i < params.length; i++) {
    const v = params[i];
    if (v == null) out.push('');
    else if (typeof v === 'string') out.push(v);
    else if (typeof v === 'number') out.push(String(v));
    else if (typeof v === 'boolean') out.push(v ? 'true' : 'false');
    else out.push(String(v));
  }
  return out;
}

function applyYouPlaceholder(text: string, currentUid: number, youText: string): string {
  if (currentUid <= 0) return text;
  const pattern = new RegExp(`#\\{([^:#]+):${currentUid}\\}`, 'g');
  return text.replace(pattern, youText);
}

function applyIndexedArgs(template: string, args: string[]): string {
  let out = template;
  for (let i = 0; i < args.length; i++) {
    const idx = i + 1;
    out = out.replace(new RegExp(`%${idx}\\$s`, 'g'), args[i]);
    out = out.replace(new RegExp(`%${idx}\\$d`, 'g'), args[i]);
  }
  return out;
}


export function stripNameUidPlaceholders(text: string): string {
  if (text.indexOf('#{') < 0) return text;
  return text.replace(/#\{([^:}]*):(\d+)\}/g, (_m: string, name: string, uid: string) => {
    const n = (name ?? '').trim();
    return n.length > 0 ? n : uid;
  });
}


function formatUnknownKeyedTip(obj: IKeyedMessage, resManager: IResourceManager, currentUid: number): string {
  const args = paramsToStrings(obj.params);
  const youText = resManager.getStringSync($r('app.string.i18n_parse_tip_you').id);
  let base = args.length > 0 ? args.join(' ') : ((obj.key ?? '').trim());
  base = applyYouPlaceholder(base, currentUid, youText);
  base = stripNameUidPlaceholders(base);
  if (base.trim().length > 0) {
    return base;
  }
  return resManager.getStringSync($r('app.string.i18n_tip_generic').id);
}


export function formatKeyedTipMessage(
  raw: string,
  resManager: IResourceManager | null,
  currentUid: number
): string {
  const trimmed = (raw ?? '').trim();
  if (!trimmed.startsWith('{')) {
    return raw ?? '';
  }
  try {
    const obj = JSON.parse(trimmed) as IKeyedMessage;
    const key = (obj.key ?? '').trim();
    if (key.length === 0) {
      return raw ?? '';
    }
    if (resManager == null) {
      const args = paramsToStrings(obj.params);
      return args.length > 0 ? args.join(' ') : raw ?? '';
    }
    const resId = keyToResId(key);
    if (resId <= 0) {
      return formatUnknownKeyedTip(obj, resManager, currentUid);
    }

    const tpl = resManager.getStringSync(resId);
    const args = paramsToStrings(obj.params);
    const youText = resManager.getStringSync($r('app.string.i18n_parse_tip_you').id);
    const applied = applyIndexedArgs(tpl, args);
    return stripNameUidPlaceholders(applyYouPlaceholder(applied, currentUid, youText));
  } catch {
    return raw ?? '';
  }
}

