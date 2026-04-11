import type { Friend } from '../model/Friend';
import type { FriendRequest } from '../model/Friend';

export interface FriendListResult {
  list: Friend[];
  errorMessage: string | null;
  code: number;
}

export interface FriendRepository {
  getFriendList(): Promise<Friend[]>;
  
  getFriendListResult?(): Promise<FriendListResult>;
  getRequestList(): Promise<FriendRequest[]>;
  approveRequest(requestId: number): Promise<boolean>;
  rejectRequest(requestId: number): Promise<boolean>;
  recallRequest(requestId: number): Promise<boolean>;
}
