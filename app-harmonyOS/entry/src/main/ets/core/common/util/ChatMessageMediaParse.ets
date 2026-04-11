

interface IImageJson {
  url?: string;
  thumbUrl?: string;
  originUrl?: string;
}

interface IVideoJson {
  url?: string;
  videoUrl?: string;
  coverUrl?: string;
  thumbUrl?: string;
}

interface IAudioJson {
  url?: string;
  duration?: number;
}


export function parseImageThumbUrl(content: string): string {
  if (!content) {
    return '';
  }
  if (content.startsWith('http')) {
    return content;
  }
  try {
    const o = JSON.parse(content) as IImageJson;
    return (o.thumbUrl ?? o.url ?? o.originUrl ?? '').trim();
  } catch {
    return '';
  }
}


export function parseImagePreviewUrl(content: string): string {
  if (!content) {
    return '';
  }
  if (content.startsWith('http')) {
    return content;
  }
  try {
    const o = JSON.parse(content) as IImageJson;
    return (o.originUrl ?? o.url ?? o.thumbUrl ?? '').trim();
  } catch {
    return '';
  }
}

export function parseVideoPlayUrl(content: string): string {
  if (!content) {
    return '';
  }
  if (content.startsWith('http')) {
    return content;
  }
  try {
    const o = JSON.parse(content) as IVideoJson;
    return (o.videoUrl ?? o.url ?? '').trim();
  } catch {
    return '';
  }
}

export function parseVideoCoverUrlFromContent(content: string): string {
  if (!content) {
    return '';
  }
  try {
    const o = JSON.parse(content) as IVideoJson;
    return (o.coverUrl ?? o.thumbUrl ?? '').trim();
  } catch {
    return '';
  }
}

export function parseVoiceUrlFromContent(content: string): string {
  if (!content) {
    return '';
  }
  if (content.startsWith('http://') || content.startsWith('https://')) {
    return content.trim();
  }
  try {
    const o = JSON.parse(content) as Record<string, string | undefined>;
    const u = o['url'] ?? o['voiceUrl'] ?? o['audioUrl'] ?? o['src'] ?? '';
    return u.trim();
  } catch {
    return '';
  }
}

export function parseVoiceDurationSec(content: string): number {
  if (!content) {
    return 0;
  }
  try {
    const o = JSON.parse(content) as IAudioJson;
    const d = o.duration ?? 0;
    return typeof d === 'number' ? d : 0;
  } catch {
    return 0;
  }
}
