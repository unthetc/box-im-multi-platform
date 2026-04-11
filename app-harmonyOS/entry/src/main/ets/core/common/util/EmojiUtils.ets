
export const emojiPattern: RegExp = /#[\u4E00-\u9FA5]{1,3};/g;

const emojiUnicodeMap: Map<string, string> = new Map<string, string>([
  ['憨笑', '😁'], ['媚眼', '😘'], ['开心', '😄'], ['坏笑', '😏'], ['可怜', '🥺'],
  ['爱心', '❤️'], ['笑哭', '😂'], ['拍手', '👏'], ['惊喜', '😲'], ['打气', '💪'],
  ['大哭', '😭'], ['流泪', '😢'], ['饥饿', '😋'], ['难受', '😣'], ['健身', '🏃'],
  ['示爱', '😍'], ['色色', '😜'], ['眨眼', '😉'], ['暴怒', '😡'], ['惊恐', '😱'],
  ['思考', '🤔'], ['头晕', '😵'], ['大吐', '🤮'], ['酷笑', '😎'], ['翻滚', '🤣'],
  ['享受', '😌'], ['鼻涕', '😤'], ['快乐', '😊'], ['雀跃', '🤩'], ['微笑', '🙂'],
  ['贪婪', '🤑'], ['红心', '❤️'], ['粉心', '💕'], ['星星', '⭐'], ['大火', '🔥'],
  ['眼睛', '👀'], ['音符', '🎵'], ['叹号', '❗'], ['问号', '❓'], ['绿叶', '🍀'],
  ['燃烧', '🔥'], ['喇叭', '📢'], ['警告', '⚠️'], ['信封', '✉️'], ['房子', '🏠'],
  ['礼物', '🎁'], ['点赞', '👍'], ['举手', '🙋'], ['喝彩', '🎉'], ['点头', '😊'],
  ['摇头', '🙅'], ['偷瞄', '👀'], ['庆祝', '🎊'], ['疾跑', '🏃'], ['打滚', '🤣'],
  ['惊吓', '😨'], ['起跳', '🦘']
]);

export function codeToUnicode(code: string): string {
  const raw = (code ?? '').trim();
  if (raw.length < 3) return raw;
  if (!raw.startsWith('#') || !raw.endsWith(';')) return raw;
  const name = raw.substring(1, raw.length - 1);
  return emojiUnicodeMap.get(name) ?? raw;
}

export function containsEmojiCode(text: string): boolean {
  const s = text ?? '';
  if (s.length === 0) return false;
  
  return s.match(emojiPattern) != null;
}


export function transformEmojiCodes(text: string): string {
  const s = text ?? '';
  if (s.length === 0) return '';
  if (!containsEmojiCode(s)) return s;
  return s.replace(emojiPattern, (m: string) => codeToUnicode(m));
}

