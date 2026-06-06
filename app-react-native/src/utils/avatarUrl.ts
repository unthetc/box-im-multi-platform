import { config } from '../config/env';

export function resolveAvatarUrl(url: string | null | undefined): string | null {
  if (!url || typeof url !== 'string' || !url.trim()) return null;
  const u = url.trim();
  if (u.startsWith('http://') || u.startsWith) return u


  const base = config.BASE_URL.replace(/\/api\/?$/, '');
  return u.startsWith('/') ? base + u : `${base}/${u}`;
}
