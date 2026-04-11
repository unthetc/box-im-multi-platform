
import http from '@ohos.net.http';
import { rememberCachedFile } from '../../../../core/common/cache/FileCacheRegistry';
import { AppConfig } from '../../../../core/common/config/AppConfig';
import { getAccessToken } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';


export interface ImageUploadResponse {
  originUrl?: string | null;
  thumbUrl?: string | null;
  url?: string | null;
}

export interface VideoUploadResponse {
  videoUrl?: string | null;
  url?: string | null;
  coverUrl?: string | null;
  duration?: number | null;
}

function buildUrl(path: string): string {
  const base = AppConfig.BASE_URL.replace(/\/$/, '');
  const p = path.replace(/^\//, '');
  return `${base}/${p}`;
}

function parseJsonResponse<T>(body: string): ApiResponse<T> {
  try {
    return JSON.parse(body) as ApiResponse<T>;
  } catch (e) {
    return { code: 500, message: e instanceof Error ? e.message : 'invalid_json', data: null } as ApiResponse<T>;
  }
}

async function postMultipartRaw(
  pathWithQuery: string,
  fileUri: string,
  remoteFileName: string,
  contentType: string
): Promise<ApiResponse<Record<string, string | number | boolean | object | null>>> {
  const url = buildUrl(pathWithQuery);
  const req = http.createHttp();
  const formItem: http.MultiFormData = {
    name: 'file',
    filePath: fileUri,
    remoteFileName: remoteFileName,
    contentType: contentType
  };
  const options: http.HttpRequestOptions = {
    method: http.RequestMethod.POST,
    header: {
      'accessToken': getAccessToken()
    },
    multiFormDataList: [formItem],
    readTimeout: 120000,
    connectTimeout: 30000
  };
  return new Promise((resolve, reject) => {
    req.request(url, options).then((res: http.HttpResponse) => {
      const body = (res.result as string) ?? '{}';
      req.destroy();
      resolve(parseJsonResponse(body));
    }).catch((err: Error) => {
      req.destroy();
      reject(err);
    });
  });
}

function normalizeImageData(raw: Record<string, string | number | boolean | object | null> | null): ImageUploadResponse {
  if (raw == null) {
    return { originUrl: null, thumbUrl: null };
  }
  const origin = (raw['originUrl'] ?? raw['url']) as string | null | undefined;
  const thumb = raw['thumbUrl'] as string | null | undefined;
  return {
    originUrl: origin ?? null,
    thumbUrl: thumb ?? null
  };
}


export async function uploadAvatarImageApi(fileUri: string): Promise<ApiResponse<ImageUploadResponse>> {
  try {
    const raw = await postMultipartRaw(
      'image/upload?isPermanent=true&thumbSize=20',
      fileUri,
      'avatar.jpg',
      'image/jpeg'
    );
    const data = normalizeImageData(raw.data as Record<string, string | number | boolean | object | null> | null);
    if (raw.code !== 200) {
      return { code: raw.code, message: raw.message ?? '', data: null };
    }
    rememberCachedFile(fileUri);
    return { code: raw.code, message: raw.message ?? '', data };
  } catch (e) {
    return { code: 500, message: e instanceof Error ? e.message : '', data: null };
  }
}

export async function uploadImageFileApi(fileUri: string): Promise<ApiResponse<ImageUploadResponse>> {
  try {
    const raw = await postMultipartRaw(
      'image/upload?isPermanent=false&thumbSize=50',
      fileUri,
      'upload.jpg',
      'image/jpeg'
    );
    const data = normalizeImageData(raw.data as Record<string, string | number | boolean | object | null> | null);
    if (raw.code !== 200) {
      return { code: raw.code, message: raw.message ?? '', data: null };
    }
    rememberCachedFile(fileUri);
    return { code: raw.code, message: raw.message ?? '', data };
  } catch (e) {
    return { code: 500, message: e instanceof Error ? e.message : '', data: null };
  }
}

export async function uploadVideoFileApi(fileUri: string): Promise<ApiResponse<VideoUploadResponse>> {
  try {
    const raw = await postMultipartRaw('video/upload', fileUri, 'upload.mp4', 'video/mp4');
    const d = raw.data as Record<string, string | number | boolean | object | null> | null;
    if (raw.code !== 200 || d == null) {
      return { code: raw.code, message: raw.message ?? '', data: null };
    }
    const data: VideoUploadResponse = {
      videoUrl: (d['videoUrl'] ?? d['url']) as string | null,
      url: d['url'] as string | null,
      coverUrl: d['coverUrl'] as string | null,
      duration: d['duration'] as number | null
    };
    rememberCachedFile(fileUri);
    return { code: raw.code, message: raw.message ?? '', data };
  } catch (e) {
    return { code: 500, message: e instanceof Error ? e.message : '', data: null };
  }
}


export async function uploadBinaryFileApi(fileUri: string, remoteName: string): Promise<ApiResponse<string>> {
  try {
    const raw = await postMultipartRaw('file/upload', fileUri, remoteName, 'application/octet-stream');
    if (raw.code !== 200) {
      return { code: raw.code, message: raw.message ?? '', data: null };
    }
    const d = raw.data;
    if (typeof d === 'string') {
      rememberCachedFile(fileUri);
      return { code: raw.code, message: raw.message ?? '', data: d };
    }
    if (d != null && typeof d === 'object') {
      const o = d as Record<string, string | number | boolean | object | null>;
      const u = (o['url'] ?? o['data']) as string | undefined;
      if (u != null && u.length > 0) {
        rememberCachedFile(fileUri);
        return { code: raw.code, message: raw.message ?? '', data: u };
      }
    }
    rememberCachedFile(fileUri);
    return { code: raw.code, message: raw.message ?? '', data: String(d ?? '') };
  } catch (e) {
    return { code: 500, message: e instanceof Error ? e.message : '', data: null };
  }
}
