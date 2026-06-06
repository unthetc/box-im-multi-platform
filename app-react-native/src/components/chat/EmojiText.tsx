const EMOJI_REGEX_G = /#([\u4E00-\u9FA5]{1,3});/g;

interface EmojiTextProps {
  content: string;
  style?: TextStyle;
  numberOfLines?: number;
}

export function EmojiText({ content, style, numberOfLines }: EmojiTextProps) {
  const parts: React.ReactNode[] = [];
  let lastIndex = 0;
  let match: RegExpExecArray | null;
  const regex = new RegExp(EMOJI_REGEX_G.source, 'g');

  while ((match = regex.exec(content)) !== null) {
    if (match.index > lastIndex) {
      parts.push(content.slice(lastIndex, match.index));
    }
    const name = match[1];
    const unicode = EMOJI_UNICODE_MAP[name];
    parts.push(unicode ?? match[0]);
    lastIndex = regex.lastIndex;
  }

  if (lastIndex < content.length) {
    parts.push(content.slice(lastIndex));
  }

  if (parts.length === 0) {
    return <Text style={style} numberOfLines={numberOfLines}>{content}</Text>;
  }

  return <Text style={style} numberOfLines={numberOfLines}>{parts.join('')}</Text>;
}
