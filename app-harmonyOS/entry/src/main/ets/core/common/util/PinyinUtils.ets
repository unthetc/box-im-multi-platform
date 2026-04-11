
import { i18n } from '@kit.LocalizationKit';

let anyLatn: i18n.Transliterator | null = null;
let latinAscii: i18n.Transliterator | null = null;

function ensureTransliterators(): void {
  if (anyLatn == null) {
    try {
      anyLatn = i18n.Transliterator.getInstance('Any-Latn');
    } catch {
      anyLatn = null;
    }
  }
  if (latinAscii == null) {
    try {
      latinAscii = i18n.Transliterator.getInstance('Latin-ASCII');
    } catch {
      latinAscii = null;
    }
  }
}

export function firstLetterForIndex(name: string): string {
  const trimmed = (name ?? '').trim();
  if (trimmed.length === 0) {
    return '#';
  }
  ensureTransliterators();
  const src = trimmed;
  let out = src;
  
  if (anyLatn != null) {
    try {
      out = anyLatn.transform(src);
    } catch {
      out = src;
    }
  }
  if (latinAscii != null) {
    try {
      out = latinAscii.transform(out);
    } catch {
    }
  }
  
  for (let i = 0; i < out.length; i++) {
    const ch = out.substring(i, i + 1);
    const up = ch.toUpperCase();
    const code = up.charCodeAt(0);
    if (code >= 65 && code <= 90) {
      return up;
    }
  }
  
  const first = src.substring(0, 1).toUpperCase();
  const code0 = first.charCodeAt(0);
  if (code0 >= 65 && code0 <= 90) return first;
  return '#';
}

