const MAX_CACHE_BYTES = 200 * 1024 * 1024; // 200MB


const CACHE_DIR = RNFS.CachesDirectoryPath + '/boxim_media';

type ManifestEntry = { url: string; path: string; size: number; at: number };
const manifest: ManifestEntry[] = [];

function normalizeExt(ext: string): string {
  const cleaned = ext.replace(/^\./, '').toLowerCase();
  return cleaned ? `.${cleaned}` : '';
}

function getExtFromFileName(fileName?: string): string {
  if (!fileName) return '';
  const base = fileName.split('?')[0].split('#')[0];
  const match = base.match(/\.([a-zA-Z0-9]+)$/);
  return normalizeExt(match?.[1] ?? '');
}

function urlToKey(url: string, fileName?: string): string {
  let h = 0;
  const s = url.split('?')[0];
  for (let i = 0; i < s.length; i++) h = ((h << 5) - h + s.charCodeAt(i)) | 0;
  const extMatch = s.match(/\.([a-zA-Z0-9]+)$/);
  const ext = getExtFromFileName(fileName) || normalizeExt(extMatch?.[1] ?? '');
  return Math.abs(h).toString(36) + '_' + s.length + ext;
}

async function ensureCacheDir(): Promise<void> {
  const exists = await RNFS.exists(CACHE_DIR);
  if (!exists) await RNFS.mkdir(CACHE_DIR);
}

  const exists = await RNFS.exists(entry.path);
  if (!exists) {
    const i = manifest.indexOf(entry);
    if (i >= 0) manifest.splice(i, 1);
    return null;
  }
  entry.at = Date.now();
  return entry.path;
}

    const e = manifest.shift()!;
    total -= e.size;
    try {
      await RNFS.unlink(e.path);
    } catch {
      // 文件可能已被系统清理，忽略
    }
  }
}

  const filename = urlToKey(url, fileName);
  const toFile = CACHE_DIR + '/' + filename;
  try {
    const token = getAccessToken();
    const headers: Record<string, string> = {};
    if (token) headers.accessToken = token;
    const { promise } = RNFS.downloadFile({
      fromUrl: url,
      toFile,
      headers: Object.keys(headers).length ? headers : undefined,
    });
    const res = await promise;
    if (res.statusCode !== 200) return url;
    const stat = await RNFS.stat(toFile);
    const size = stat.size || 0;
    manifest.push({ url, path: toFile, size, at: Date.now() });
    await evict();
    return toFile;
  } catch {
    return url;
  }
}

    const files = await RNFS.readDir(CACHE_DIR);
    for (const f of files) {
      try {
        await RNFS.unlink(f.path);
      } catch {
        // 忽略单文件删除失败
      }
    }
  } catch {
    // 目录不存在等忽略
  }
  manifest.length = 0;
}
