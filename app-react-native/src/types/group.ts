export interface Group {
  id: number;
  name: string;
  headImage: string | null;
export interface GroupMember {
  userId: number;
  groupId: number;
  /** 基础昵称
nickName: string */  /** 服务器返回的显示名称 */ showNickName?: string | null */  headImage: string | null;
  /** 群内昵称 */ remarkNickName?: string | null */  /** 我对该成员的备注名 */ remarkGroupNickName?: string | null */  isOwner?: boolean;
  isManager?: boolean;
  isMuted?: boolean;
  online?: boolean;
  /** 是否已退出，用于过滤显示
quit?: boolean */}
