
export interface Friend {
  id: number;
  nickName: string;
  headImage: string | null;
  remarkNickName: string | null;
  online: boolean;
  isDnd: boolean;
  isTop: boolean;
  
  deleted?: boolean;
  companyName?: string | null;
}


export interface FriendRequest {
  id: number;
  senderId: number;
  senderNickName: string;
  senderHeadImage: string | null;
  receiverId: number;
  message: string | null;
  status: number;
  requestTime: number;
}
