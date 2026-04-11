
export interface Group {
  id: number;
  name: string;
  headImage: string | null;
  headImageThumb: string | null;
  ownerId: number;
  notice: string | null;
  remarkGroupName: string | null;
  isDnd: boolean;
  isTop: boolean;
  isMuted: boolean;
  isAllMuted: boolean;
  isAllowInvite: boolean;
  isAllowShareCard: boolean;
  quit: boolean;
  dissolve: boolean;
  isBanned: boolean;
  reason: string | null;
  memberCount: number;
}


export interface GroupMember {
  groupId: number;
  userId: number;
  nickName: string;
  headImage: string | null;
  remarkNickName: string | null;
  isManager: boolean;
  isMuted: boolean;
  online: boolean;
  quit: boolean;
}
