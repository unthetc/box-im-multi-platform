
import fs from '@ohos.file.fs';
import { BOXIM_MEDIA_CACHE_DIR } from './BoxImMediaCacheDir';


export const FILE_CACHE_REGISTRY_MAX_ENTRIES = 200;
const pathsInOrder: string[] = [];
const pathSet: Set<string> = new Set();

function tryUnlinkManagedFile(path: string): void {
  if (path.indexOf(`/${BOXIM_MEDIA_CACHE_DIR}/`) < 0) {
    return;
  }
  try {
    fs.unlinkSync(path);
  } catch (_e) {
  }
}

export function rememberCachedFile(localPath: string): void {
  if (localPath.length === 0) {
    return;
  }
  if (pathSet.has(localPath)) {
    const idx = pathsInOrder.indexOf(localPath);
    if (idx >= 0) {
      pathsInOrder.splice(idx, 1);
    }
  }
  pathSet.add(localPath);
  pathsInOrder.push(localPath);
  evictOverLimit();
}

export function evictOverLimit(maxEntries: number = FILE_CACHE_REGISTRY_MAX_ENTRIES): void {
  while (pathsInOrder.length > maxEntries) {
    const old = pathsInOrder.shift();
    if (old != null && old.length > 0) {
      pathSet.delete(old);
      tryUnlinkManagedFile(old);
    }
  }
}

export function clearRegistry(): void {
  pathsInOrder.length = 0;
  pathSet.clear();
}
