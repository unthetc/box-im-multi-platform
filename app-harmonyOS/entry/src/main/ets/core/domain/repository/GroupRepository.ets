import type { Group, GroupMember } from '../model/Group';

export interface GroupListResult {
  list: Group[];
  errorMessage: string | null;
  code: number;
}

export interface GroupRepository {
  getGroupList(): Promise<Group[]>;
  
  getGroupListResult?(): Promise<GroupListResult>;
  getGroupDetail(groupId: number): Promise<Group | null>;
  createGroup(name: string, notice?: string | null): Promise<Group | null>;
  updateGroup(group: Group): Promise<boolean>;
  getGroupMembers(groupId: number): Promise<GroupMember[]>;
  inviteMembers(groupId: number, friendIds: number[]): Promise<boolean>;
  quitGroup(groupId: number): Promise<boolean>;
  dissolveGroup(groupId: number): Promise<boolean>;
}
