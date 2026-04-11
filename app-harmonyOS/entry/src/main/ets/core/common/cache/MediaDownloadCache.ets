
import http from '@ohos.net.http';
import fs from '@ohos.file.fs';
import common from '@ohos.app.ability.common';
import fileUri from '@ohos.file.fileuri';
import Want from '@ohos.app.ability.Want';
import { getAppContext } from '../AppContextHolder';
import { AppConfig } from '../config/AppConfig';
import { rememberCachedFile } from './FileCacheRegistry';
import { BOXIM_MEDIA_CACHE_DIR } from './BoxImMediaCacheDir';

function urlHash(url: string): string {
  let h = 0;
  for (let i = 0; i < url.length; i++) {
    h = ((h << 5) - h) + url.charCodeAt(i);
    h |= 0;
  }
  return `${Math.abs(h)}`;
}

export function resolveMediaRemoteUrl(pathOrUrl: string): string {
  const t = (pathOrUrl ?? '').trim();
  if (t.length === 0) {
    return '';
  }
  if (t.startsWith('http://') || t.startsWith('https://')) {
    return t;
  }
  const base = AppConfig.BASE_URL.replace(/\/$/, '');
  const p = t.replace(/^\//, '');
  return `${base}/${p}`;
}

function tryExistingLocalPath(raw: string): string | null {
  let t = raw.trim();
  if (t.startsWith('file://')) {
    t = t.substring('file://'.length);
  }
  if (!t.startsWith('/')) {
    return null;
  }
  try {
    fs.accessSync(t);
    return t;
  } catch (_e) {
    return null;
  }
}

function getCacheBaseDir(): string | null {
  const ctx = getAppContext() as common.UIAbilityContext | null;
  if (ctx == null) {
    return null;
  }
  const d = ctx.cacheDir;
  if (d == null || d.length === 0) {
    return null;
  }
  return `${d}/${BOXIM_MEDIA_CACHE_DIR}`;
}


export async function ensureRemoteMediaCached(
  remoteUrlRaw: string,
  category: 'video' | 'voice' | 'file',
  fileExt: string
): Promise<string | null> {
  const localHit = tryExistingLocalPath(remoteUrlRaw);
  if (localHit != null) {
    return localHit;
  }
  const remoteUrl = resolveMediaRemoteUrl(remoteUrlRaw);
  if (remoteUrl.length === 0) {
    return null;
  }
  if (!remoteUrl.startsWith('http://') && !remoteUrl.startsWith('https://')) {
    return null;
  }
  const base = getCacheBaseDir();
  if (base == null) {
    return null;
  }
  const ext = fileExt.replace(/^\./, '');
  const safeExt = ext.length > 0 ? ext : 'bin';
  const dir = `${base}/${category}`;
  const filePath = `${dir}/f_${urlHash(remoteUrl)}.${safeExt}`;
  try {
    fs.accessSync(filePath);
    rememberCachedFile(filePath);
    return filePath;
  } catch (_e) {
  }
  try {
    fs.mkdirSync(dir, true);
  } catch (_e) {
  }
  const req = http.createHttp();
  try {
    const res = await req.request(remoteUrl, {
      method: http.RequestMethod.GET,
      expectDataType: http.HttpDataType.ARRAY_BUFFER,
      connectTimeout: 30000,
      readTimeout: 120000
    });
    if (res.responseCode !== 200 || res.result == null) {
      return null;
    }
    const buf = res.result as ArrayBuffer;
    const file = fs.openSync(filePath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
    try {
      fs.writeSync(file.fd, buf);
    } finally {
      fs.closeSync(file);
    }
    rememberCachedFile(filePath);
    return filePath;
  } catch (_e) {
    try {
      fs.unlinkSync(filePath);
    } catch (__) {
    }
    return null;
  } finally {
    req.destroy();
  }
}

export function getFileExtFromDisplayName(displayName: string): string {
  const n = (displayName ?? '').trim();
  const idx = n.lastIndexOf('.');
  if (idx <= 0 || idx >= n.length - 1) {
    return 'bin';
  }
  return n.substring(idx + 1).toLowerCase();
}


export async function openCachedFileWithSystemApp(localPath: string): Promise<boolean> {
  const ctx = getAppContext() as common.UIAbilityContext | null;
  if (ctx == null || localPath.length === 0) {
    return false;
  }
  try {
    const uri = fileUri.getUriFromPath(localPath);
    const want: Want = {
      action: 'ohos.want.action.viewData',
      uri: uri,
      type: '*/*'
    };
    await ctx.startAbility(want);
    return true;
  } catch (_e) {
    return false;
  }
}
