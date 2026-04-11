
let pendingAtUserIds: number[] = [];

export function setPendingAtUserIds(userIds: number[]): void {
  pendingAtUserIds = Array.isArray(userIds) ? userIds.slice() : [];
}

export function takePendingAtUserIds(): number[] {
  const t = pendingAtUserIds.slice();
  pendingAtUserIds = [];
  return t;
}
