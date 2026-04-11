
export enum ChatType {
  PRIVATE = 'PRIVATE',
  GROUP = 'GROUP',
  SYSTEM = 'SYSTEM'
}


export interface Chat {
  id: string;
  type: ChatType;
  targetId: number;
  showName: string;
  headImage: string | null;
  lastContent: string | null;
  lastSendTime: number;
  unreadCount: number;
  isDnd: boolean;
  isTop: boolean;
  atMe: boolean;
  atAll: boolean;
  
  localClearedAt?: number;
  isOnline?: boolean;
  sendNickName?: string | null;
  companyName?: string | null;
}
