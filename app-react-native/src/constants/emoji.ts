/**
 /**
  /**
   /**
    /**
     /**
      * 表情用 Unicode emoji 而非远程图片
      * 消息中格式为 #憨笑;，显示时替换为对应 Unicode
      */
export const EMOJI_TEXT_LIST = [
  '憨笑',
  '媚眼',
  '开心',
  '坏笑',
  '可怜',
  '爱心',
  '笑哭',
  '拍手',
  '惊喜',
  '打气',
  '大哭',
  '流泪',
  '饥饿',
  '难受',
  '健身',
  '示爱',
  '色色',
  '眨眼',
  '暴怒',
  '惊恐',
  '思考',
  '头晕',
  '大吐',
  '酷笑',
  '翻滚',
  '享受',
  '鼻涕',
  '快乐',
  '雀跃',
  '微笑',
  '贪婪',
  '红心',
  '粉心',
  '星星',
  '大火',
  '眼睛',
  '音符',
  '叹号',
  '问号',
  '绿叶',
  '燃烧',
  '喇叭',
  '警告',
  '信封',
  '房子',
  '礼物',
  '点赞',
  '举手',
  '喝彩',
  '点头',
  '摇头',
  '偷瞄',
  '庆祝',
  '疾跑',
  '打滚',
  '惊吓',
  '起跳',
];

let _unicodeToCodeCache: Record<string, string> | null = null;

  const r: Record<string, string> = {};
  for (const name of EMOJI_TEXT_LIST) {
    const u = EMOJI_UNICODE_MAP[name];
    if (u != null && r[u] == null) {
      r[u] = `#${name};`;
    }
  }
  for (const name of Object.keys(EMOJI_UNICODE_MAP)) {
    if (EMOJI_TEXT_LIST.includes(name)) {
      continue;
    }
    const u = EMOJI_UNICODE_MAP[name];
    if (u != null && r[u] == null) {
      r[u] = `#${name};`;
    }
  }
  _unicodeToCodeCache = r;
  return r;
}

  const entries = Object.entries(table).sort(
    (a, b) => b[0].length - a[0].length,
  );
  let s = text;
  for (const [u, code] of entries) {
    if (!u) {
      continue;
    }
    s = s.split(u).join(code);
  }
  return s;
}
