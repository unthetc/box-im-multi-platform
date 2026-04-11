
import http from '@ohos.net.http';
import { AppConfig } from '../common/config/AppConfig';
import { ApiResponse, isApiSuccess } from './model/ApiResponse';
import { log } from '../common/util/Logger';

const DEFAULT_HEADERS: Record<string, string> = {
  'Content-Type': 'application/json'
};

let globalAccessToken: string = '';
let globalRefreshToken: string = '';
let unauthorizedHandler: (() => Promise<boolean>) | null = null;
let refreshInFlight: Promise<boolean> | null = null;

export function setUnauthorizedHandler(handler: (() => Promise<boolean>) | null): void {
  unauthorizedHandler = handler;
}

async function tryRefreshTokenOnce(url: string): Promise<boolean> {
  
  if (url.indexOf('/refreshToken') >= 0) {
    return false;
  }
  if (unauthorizedHandler == null) {
    return false;
  }
  if (refreshInFlight != null) {
    return await refreshInFlight;
  }
  refreshInFlight = (async (): Promise<boolean> => {
    try {
      log('Auth', '401 -> try refreshToken');
      const ok = await unauthorizedHandler();
      log('Auth', `refreshToken result=${ok}`);
      return ok;
    } catch {
      return false;
    } finally {
      refreshInFlight = null;
    }
  })();
  return await refreshInFlight;
}

export function setAccessToken(token: string): void {
  globalAccessToken = token;
}

export function setRefreshToken(token: string): void {
  globalRefreshToken = token;
}

export function getAccessToken(): string {
  return globalAccessToken;
}

function buildHeaders(extra?: object): Record<string, string> {
  const h: Record<string, string> = { 'Content-Type': 'application/json' };
  if (extra != null) {
    const e = extra as Record<string, string>;
    const keys = Object.keys(e);
    for (let i = 0; i < keys.length; i++) {
      h[keys[i]] = e[keys[i]];
    }
  }
  if (globalAccessToken.length > 0) {
    h['accessToken'] = globalAccessToken;
  }
  return h;
}

function buildUrl(path: string): string {
  return path.startsWith('http') ? path : `${AppConfig.BASE_URL.replace(/\/$/, '')}/${path.replace(/^\//, '')}`;
}

function getHttpStatusCode(res: http.HttpResponse): number {
  
  const code = res.responseCode;
  return typeof code === 'number' ? code : 0;
}

function normalizeBody(res: http.HttpResponse): string {
  const raw = res.result;
  if (typeof raw === 'string') {
    return raw;
  }
  try {
    return JSON.stringify(raw);
  } catch {
    return '';
  }
}

function parseResponseSafe<T>(res: http.HttpResponse, url: string): ApiResponse<T> {
  const body = normalizeBody(res);
  try {
    const parsed = JSON.parse(body) as ApiResponse<T>;
    
    if (parsed != null && typeof parsed.code === 'number') {
      if (!isApiSuccess(parsed)) {
        log('HTTP', `resp fail url=${url} code=${parsed.code} msg=${parsed.message ?? ''}`);
      }
      return parsed;
    }
    return { code: getHttpStatusCode(res) || 500, message: 'Invalid ApiResponse shape', data: null };
  } catch (_e) {
    const status = getHttpStatusCode(res);
    const snippet = body.length > 200 ? body.substring(0, 200) : body;
    const msg = `Non-JSON response from ${url} (HTTP ${status}): ${snippet}`;
    log('HTTP', `resp nonjson url=${url} http=${status} snippet=${snippet}`);
    return { code: status || 500, message: msg, data: null };
  }
}

export function httpGet<T>(path: string): Promise<ApiResponse<T>> {
  const url = buildUrl(path);
  const doOnce = (): Promise<ApiResponse<T>> => {
    const req = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.GET,
      header: buildHeaders(),
      readTimeout: 15000,
      connectTimeout: 15000
    };
    return new Promise((resolve, reject) => {
      req.request(url, options).then((res: http.HttpResponse) => {
        const json: ApiResponse<T> = parseResponseSafe<T>(res, url);
        req.destroy();
        resolve(json);
      }).catch((err: Error) => {
        req.destroy();
        log('HTTP', `GET err url=${url} msg=${err.message ?? ''}`);
        reject(err);
      });
    });
  };
  return doOnce().then(async (r: ApiResponse<T>) => {
    if (r.code === 401 && await tryRefreshTokenOnce(url)) {
      return await doOnce();
    }
    return r;
  });
}

export function httpPost<T>(path: string, body: object): Promise<ApiResponse<T>> {
  const url = buildUrl(path);
  const payload = JSON.stringify(body);
  const doOnce = (): Promise<ApiResponse<T>> => {
    const req = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: buildHeaders(),
      extraData: payload,
      readTimeout: 15000,
      connectTimeout: 15000
    };
    return new Promise((resolve, reject) => {
      req.request(url, options).then((res: http.HttpResponse) => {
        const json: ApiResponse<T> = parseResponseSafe<T>(res, url);
        req.destroy();
        resolve(json);
      }).catch((err: Error) => {
        req.destroy();
        log('HTTP', `POST err url=${url} msg=${err.message ?? ''}`);
        reject(err);
      });
    });
  };
  return doOnce().then(async (r: ApiResponse<T>) => {
    if (r.code === 401 && await tryRefreshTokenOnce(url)) {
      return await doOnce();
    }
    return r;
  });
}

export function httpPut<T>(path: string, body?: object): Promise<ApiResponse<T>> {
  const url = buildUrl(path);
  const payload = body != null ? JSON.stringify(body) : '';
  const doOnce = (): Promise<ApiResponse<T>> => {
    const req = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.PUT,
      header: buildHeaders(),
      extraData: payload,
      readTimeout: 15000,
      connectTimeout: 15000
    };
    return new Promise((resolve, reject) => {
      req.request(url, options).then((res: http.HttpResponse) => {
        const json: ApiResponse<T> = parseResponseSafe<T>(res, url);
        req.destroy();
        resolve(json);
      }).catch((err: Error) => {
        req.destroy();
        log('HTTP', `PUT err url=${url} msg=${err.message ?? ''}`);
        reject(err);
      });
    });
  };
  return doOnce().then(async (r: ApiResponse<T>) => {
    if (r.code === 401 && await tryRefreshTokenOnce(url)) {
      return await doOnce();
    }
    return r;
  });
}

export function httpPutWithHeaders<T>(path: string, headers: object): Promise<ApiResponse<T>> {
  const url = buildUrl(path);
  const doOnce = (): Promise<ApiResponse<T>> => {
    const req = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.PUT,
      header: buildHeaders(headers),
      readTimeout: 15000,
      connectTimeout: 15000
    };
    return new Promise((resolve, reject) => {
      req.request(url, options).then((res: http.HttpResponse) => {
        const json: ApiResponse<T> = parseResponseSafe<T>(res, url);
        req.destroy();
        resolve(json);
      }).catch((err: Error) => {
        req.destroy();
        log('HTTP', `PUT err url=${url} msg=${err.message ?? ''}`);
        reject(err);
      });
    });
  };
  return doOnce().then(async (r: ApiResponse<T>) => {
    if (r.code === 401 && await tryRefreshTokenOnce(url)) {
      return await doOnce();
    }
    return r;
  });
}

export function httpDelete<T>(path: string): Promise<ApiResponse<T>> {
  const url = buildUrl(path);
  const doOnce = (): Promise<ApiResponse<T>> => {
    const req = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.DELETE,
      header: buildHeaders(),
      readTimeout: 15000,
      connectTimeout: 15000
    };
    return new Promise((resolve, reject) => {
      req.request(url, options).then((res: http.HttpResponse) => {
        const json: ApiResponse<T> = parseResponseSafe<T>(res, url);
        req.destroy();
        resolve(json);
      }).catch((err: Error) => {
        req.destroy();
        log('HTTP', `DELETE err url=${url} msg=${err.message ?? ''}`);
        reject(err);
      });
    });
  };
  return doOnce().then(async (r: ApiResponse<T>) => {
    if (r.code === 401 && await tryRefreshTokenOnce(url)) {
      return await doOnce();
    }
    return r;
  });
}


export function httpDeleteWithBody<T>(path: string, body: object): Promise<ApiResponse<T>> {
  const url = buildUrl(path);
  const payload = JSON.stringify(body);
  const doOnce = (): Promise<ApiResponse<T>> => {
    const req = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.DELETE,
      header: buildHeaders(),
      extraData: payload,
      readTimeout: 15000,
      connectTimeout: 15000
    };
    return new Promise((resolve, reject) => {
      req.request(url, options).then((res: http.HttpResponse) => {
        const json: ApiResponse<T> = parseResponseSafe<T>(res, url);
        req.destroy();
        resolve(json);
      }).catch((err: Error) => {
        req.destroy();
        log('HTTP', `DELETE(body) err url=${url} msg=${err.message ?? ''}`);
        reject(err);
      });
    });
  };
  return doOnce().then(async (r: ApiResponse<T>) => {
    if (r.code === 401 && await tryRefreshTokenOnce(url)) {
      return await doOnce();
    }
    return r;
  });
}

export { isApiSuccess };
