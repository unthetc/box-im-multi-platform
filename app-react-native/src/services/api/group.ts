export function getGroupList() {
  return api.get<Group[]>('group/list');
}

export function getGroupInfo(groupId: number) {
  return api.get<Group>(`group/find/${groupId}`);
}

export function getGroupMembers(groupId: number) {
  return api.get<GroupMember[]>(`group/members/${groupId}`);
}

export function createGroup(name: string, userIds: number[]) {
  return api.post<Group>('group/create', { name, userIds });
}

export function modifyGroup(
  id: number,
  name?: string,
  notice?: string,
  headImage?: string | null,
  headImageThumb?: string | null,
  remarkGroupName?: string | null,
  remarkNickName?: string | null,
) {
  // 使用 id 字段，并支持头像、群备注、我在本群昵称
  return api.put<unknown>('group/modify', {
    id,
    name,
    notice,
    headImage,
    headImageThumb,
    remarkGroupName,
    remarkNickName,
  });
}

export function inviteMembers(groupId: number, friendIds: number[]) {
  // 参数 { groupId, friendIds }
  return api.post<unknown>('group/invite', { groupId, friendIds });
}

export function removeMembers(groupId: number, userIds: number[]) {
  // body { groupId, userIds }
  return api.delete<unknown>('group/members/remove', { groupId, userIds });
}

export function setGroupDnd(groupId: number, isDnd: boolean) {
  return api.put<unknown>('group/dnd', { groupId, isDnd });
}

export function setGroupTop(groupId: number, isTop: boolean) {
  return api.put<unknown>('group/top', { groupId, isTop });
}

export function setGroupMuted(groupId: number, isMuted: boolean) {
  return api.put<unknown>('group/muted', { groupId, isMuted });
}

export function quitGroup(groupId: number) {
  return api.delete<unknown>(`group/quit/${groupId}`);
}

export function dissolveGroup(groupId: number) {
  return api.delete<unknown>('group/delete', { groupId });
}

export function generateGroupQrcodeToken(groupId: number) {
  return api.get<{ token: string; expiredIn: number }>(
    `group/qrcode/token/${groupId}`,
  );
}

export function generateGroupCardToken(groupId: number) {
  return api.get<GroupCardTokenDto>(`group/card/token/${groupId}`);
}

export function joinByToken(req: { token: string; type: 'QRCODE' | 'CARD' }) {
  return api.post<Group>('group/join', req);
}

export function muteMembers(groupId: number, userIds: number[], isMuted: boolean) {
  return api.put<unknown>('group/members/muted', { groupId, userIds, isMuted });
}

export function addManagers(  return api.post<unknown>('group/manager/add', { groupId, userIds });
}

export function removeManagers(  return api.delete<unknown>('group/manager/remove', { groupId, userIds });
}
