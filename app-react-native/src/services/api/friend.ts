export function getFriendList() {
  return api.get<Friend[]>('friend/list');
}

export function getFriendRequestList() {
  return api.get<FriendRequest[]>('friend/request/list');
}

export function approveFriendRequest(id: number) {
  return api.post<unknown>(`friend/request/approve?id=${id}`);
}

export function rejectFriendRequest(id: number) {
  return api.post<unknown>(`friend/request/reject?id=${id}`);
}

export function recallFriendRequest(id: number) {
  return api.post<unknown>(`friend/request/recall?id=${id}`);
}

export function updateFriendRemark(friendId: number, remarkNickName: string) {
  return api.put<unknown>('friend/update/remark', { friendId, remarkNickName });
}

export function deleteFriend(friendId: number) {
  return api.delete<unknown>(`friend/delete/${friendId}`);
}

export function addToBlacklist(userId: number) {
  return api.post<unknown>(`blacklist/add?userId=${userId}`);
}

export function removeFromBlacklist(userId: number) {
  return api.delete<unknown>(`blacklist/remove?userId=${userId}`);
}

export function setFriendDnd(friendId: number, isDnd: boolean) {
  return api.put<unknown>('friend/dnd', { friendId, isDnd });
}

export function setFriendTop(friendId: number, isTop: boolean) {
  return api.put<unknown>('friend/top', { friendId, isTop });
}

export function searchUser(name: string) {
  return api.get<UserSearchItem[]>(`user/search?name=${encodeURIComponent(name)}`);
}
