export interface Friend {
  id: number;
  userName: string;
  nickName: string;
  headImage: string | null;
  headImageThumb?: string | null;
  remarkNickName?: string | null;
  signature?: string | null;
  sex?: number;
  online?: boolean;
  onlineTerminal?: number;
  isDnd?: boolean;
  isTop?: boolean;
export interface FriendRequest {
  id: number;
  sendId: number;
  recvId: number;
  sendNickName: string;
  sendHeadImage?: string | null;
export interface UserSearchItem {
  id: number;
  userName: string;
  nickName: string;
  headImage: string | null;
  isFriend?: boolean;
}
