export async function login(params: LoginRequest): Promise<LoginResponse> {
  const res = await api.post<LoginResponse>('login', {
    ...params,
    terminal: params.terminal ?? 1,
  });
  if (res.code !== 200 || !res.data) {
    throw new Error(res.message || '登录失败');
  }
  const data = res.data;
  setAccessToken(data.accessToken);
  setRefreshToken(data.refreshToken);
  return data;
}

export async function getUserSelf(): Promise<UserInfo> {
  const res = await api.get<UserInfo>('user/self');
  if (res.code !== 200 || !res.data) {
    throw new Error(res.message || '获取用户信息失败');
  }
  return res.data;
}

export function setAuthTokens(access: string, refresh: string): void {
  setAccessToken(access);
  setRefreshToken(refresh);
}

export function clearAuthTokens(): void {
  setAccessToken(null);
  setRefreshToken(null);
}

export async function register(params: RegisterRequest): Promise<LoginResponse> {
  const res = await api.post<LoginResponse>('register', {
    userName: params.userName.trim(),
    nickName: params.nickName.trim(),
    mode: params.mode ?? 'username',
    password: params.password,
    confirmPassword: params.confirmPassword ?? params.password,
    captchaId: params.captchaId,
    captchaCode: params.captchaCode.trim(),
  });
  if (res.code !== 200 || !res.data) {
    throw new Error(res.message || '注册失败');
  }
  const data = res.data;
  setAccessToken(data.accessToken);
  setRefreshToken(data.refreshToken);
  return data;
}

export async function resetPwd(params: ResetPwdRequest): Promise<void> {
  const res = await api.put<unknown>('resetPwd', params);
  if (res.code !== 200) {
    throw new Error(res.message || '重置失败');
  }
}

export async function confirmQrLogin(code: string): Promise<void> {
  const res = await api.post<unknown>('qrLogin/confirm', { code });
  if (res.code !== 200) {
    throw new Error(res.message || '扫码登录确认失败');
  }
}

export async function cancelQrLogin(code: string): Promise<void> {
  const res = await api.delete<unknown>('qrLogin/cancel', { code });
  if (res.code !== 200) {
    throw new Error(res.message || '扫码登录取消失败');
  }
}

export function getCaptchaImageCode() {
  return api.post<{ id: string; img?: string; image?: string }>(
    'captcha/img/code',
    {},
  );
}

export function verifyCaptchaImageCode(req: { id: string; code: string }) {
  const path = `captcha/img/vertify?id=${encodeURIComponent(req.id)}&code=${encodeURIComponent(req.code.trim())}`;
  return api.get<boolean>(path);
}
