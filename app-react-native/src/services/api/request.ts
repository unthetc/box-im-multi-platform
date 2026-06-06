import { config } from '../../config/env';
import type { ApiResponse } from '../../types/api';

let baseURL: string = config.BASE_URL;
let accessToken: string | null = null;
let refreshToken: string | null = null;
let onUnauthorized: (() => void) | null = null;
let onTokenRefreshed: ((
  tokens: { accessToken: string; refreshToken: string | null },
) => void) | null = null;

export function setBaseURL(url: string): void {
  baseURL = url;
}

export function setAccessToken(token: string | null): void {
  accessToken = token;
}

export function getAccessToken(): string | null {
  return accessToken;
}

export function setRefreshToken(token: string | null): void {
  refreshToken = token;
}

export function setOnUnauthorized(callback: (() => void) | null): void {
  onUnauthorized = callback;
}

export function setOnTokenRefreshed(
  callback:
    | ((tokens: { accessToken: string; refreshToken: string | null }) => void)
    | null,
): void {
  onTokenRefreshed = callback;
}

let isRefreshing = false;
const requestQueue: Array<() => void> = [];

async function doRefreshToken(): Promise<boolean> {
  const rt = refreshToken;
  if (!rt) return false;
  const url = `${baseURL.replace(/\/$/, '')}/refreshToken`;
  const res = await fetch(url, {
    method: 'PUT',
    headers: { refreshToken: rt, 'Content-Type': 'application/json' },
  });
  const json = (await res.json().catch(() => ({}))) as ApiResponse<{
    accessToken: string;
    refreshToken: string;
    expireIn?: number;
  }>;
  if (res.ok && json.code === 200 && json.data?.accessToken) {
    accessToken = json.data.accessToken;
    if (json.data.refreshToken) refreshToken = json.data.refreshToken;
    onTokenRefreshed?.({
      accessToken: accessToken,
      refreshToken: refreshToken,
    });
    return true;
  }
  return false;
}

export async function refreshAccessToken(): Promise<boolean> {
  return doRefreshToken();
}

export interface RequestOptions {
  method?: string;
  body?: object;
  headers?: Record<string, string>;
}

export async function request<T = unknown>(
  path: string,
  options: RequestOptions = {},
): Promise<ApiResponse<T>> {
  const { method = 'GET', body, headers: customHeaders } = options;
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...customHeaders,
  };
  if (accessToken) {
    headers.accessToken = accessToken;
  }
  const url = path.startsWith('http')
    ? path
    : `${baseURL.replace(/\/$/, '')}/${path.replace(/^\//, '')}`;

  const fetchBody = body != null ? JSON.stringify(body) : undefined;
  let res = await fetch(url, {
    method,
    headers,
    body: fetchBody,
  });
  let data = (await res.json().catch(() => ({}))) as ApiResponse<T>;

  const isUnauthorized = res.status === 401 || data.code === 401;
  if (isUnauthorized && refreshToken) {
    if (isRefreshing) {
      await new Promise<void>(resolve => requestQueue.push(resolve));
      return request<T>(path, options);
    }
    isRefreshing = true;
    const ok = await doRefreshToken();
    if (ok) {
      requestQueue.forEach(cb => cb());
      requestQueue.length = 0;
      isRefreshing = false;
      return request<T>(path, options);
    }
    requestQueue.forEach(cb => cb());
    requestQueue.length = 0;
    isRefreshing = false;
    accessToken = null;
    refreshToken = null;
    onUnauthorized?.();
    return data;
  }

  return data;
}

export const api = {
  get: <T>(path: string) => request<T>(path, { method: 'GET' }),
  post: <T>(path: string, body?: object) => request<T>(path, { method: 'POST', body }),
  put: <T>(path: string, body?: object) => request<T>(path, { method: 'PUT', body }),
  delete: <T>(path: string, body?: object) => request<T>(path, { method: 'DELETE', body }),
};
