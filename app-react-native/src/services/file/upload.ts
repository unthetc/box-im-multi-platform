/**
 /**
  /**
   /**
    /**
     /**
      * 接口：/image/upload、/file/upload、/video/upload
      * 支持可选 onProgress 用于聊天发送时展示进度条
      */
const BASE = config.BASE_URL.replace(/\/$/, '');

export interface UploadResult {
  code: number;
  message?: string;
  data?: string | ImageUploadData;
}

function getToken(): string {
  const t = getAccessToken();
  if (!t) throw new Error('未登录');
  return t;
}

    const xhr = new XMLHttpRequest();
    xhr.open('POST', url);
    Object.entries(headers).forEach(([k, v]) => xhr.setRequestHeader(k, v));
    xhr.upload.onprogress = (e) => {
      if (onProgress && e.lengthComputable && e.total > 0) {
        onProgress(Math.min(99, Math.round((e.loaded / e.total) * 100)));
      }
    };
    xhr.onload = () => {
      if (onProgress) onProgress(100);
      if (xhr.status >= 200 && xhr.status < 300) resolve(xhr.responseText);
      else reject(new Error(xhr.responseText || `HTTP ${xhr.status}`));
    };
    xhr.onerror = () => reject(new Error('网络错误'));
    xhr.send(form);
  });
}

  const token = getToken();
  const form = new FormData();
  form.append('file', {
    uri,
    name: 'image.jpg',
    type: 'image/jpeg',
  } as unknown as Blob);
  const params: string[] = [];
  if (options?.isPermanent != null) {
    params.push(`isPermanent=${encodeURIComponent(String(options.isPermanent))}`);
  }
  if (options?.thumbSize != null) {
    params.push(`thumbSize=${encodeURIComponent(String(options.thumbSize))}`);
  }
  const url = `${BASE}/image/upload${params.length ? `?${params.join('&')}` : ''}`;
  const headers: Record<string, string> = { accessToken: token };
  const text = onProgress
    ? await xhrUpload(url, form, headers, onProgress)
    : await fetch(url, { method: 'POST', headers, body: form }).then((r) => r.text());
  const json = JSON.parse(text) as UploadResult;
  if (json.code !== 200 || json.data == null) throw new Error(json.message ?? '上传失败');
  const d = json.data;
  if (typeof d === 'string') {
    return { originUrl: d, thumbUrl: d };
  }
  const origin = d.originUrl ?? d.url ?? '';
  const thumb = d.thumbUrl ?? d.originUrl ?? d.url ?? '';
  return { originUrl: origin || thumb, thumbUrl: thumb || origin };
}

  const token = getToken();
  const form = new FormData();
  form.append('file', {
    uri,
    name: fileName ?? 'file',
    type: 'application/octet-stream',
  } as unknown as Blob);
  const url = `${BASE}/file/upload`;
  const headers: Record<string, string> = { accessToken: token };
  const text = onProgress
    ? await xhrUpload(url, form, headers, onProgress)
    : await fetch(url, { method: 'POST', headers, body: form }).then((r) => r.text());
  const json = JSON.parse(text) as UploadResult;
  if (json.code !== 200 || !json.data) throw new Error(json.message ?? '上传失败');
  return json.data;
}

export interface VideoUploadData {
  videoUrl?: string;
  coverUrl?: string;
  url?: string;
}

  const token = getToken();
  const form = new FormData();
  form.append('file', {
    uri,
    name: 'video.mp4',
    type: 'video/mp4',
  } as unknown as Blob);
  const url = `${BASE}/video/upload`;
  const headers: Record<string, string> = { accessToken: token };
  const text = onProgress
    ? await xhrUpload(url, form, headers, onProgress)
    : await fetch(url, { method: 'POST', headers, body: form }).then((r) => r.text());
  const json = JSON.parse(text) as UploadResult;
  if (json.code !== 200 || !json.data) throw new Error(json.message ?? '上传失败');
  const data = json.data as string | VideoUploadData;
  if (typeof data === 'string') {
    return { videoUrl: data, coverUrl: '' };
  }
  const videoUrl = data.videoUrl ?? data.url ?? '';
  const coverUrl = data.coverUrl ?? '';
  if (!videoUrl) {
    throw new Error(json.message ?? '上传失败');
  }
  return { videoUrl, coverUrl };
}
