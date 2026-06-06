export function getUserFind(id: number) {
  return api.get<UserInfo>(`user/find/${id}`);
}

export function updateUser(data: Partial<UserInfo> & { id: number }) {
  return api.put<unknown>('user/update', data);
}

export function modifyPwd(oldPassword: string, newPassword: string) {
  return api.put<unknown>('modifyPwd', { oldPassword, newPassword });
}

export function unregister() {
  return api.delete<unknown>('unregister');
}

export function bindPhone(phone: string, code: string) {
  return api.put<unknown>('user/bindPhone', { phone, code });
}

export function bindEmail(email: string, code: string) {
  return api.put<unknown>('user/bindEmail', { email, code });
}

export function sendMailCode(
  email: string,
  captcha?: { id: string; code: string },
) {
  return api.post<unknown>('captcha/mail/code', { email, ...captcha });
}
