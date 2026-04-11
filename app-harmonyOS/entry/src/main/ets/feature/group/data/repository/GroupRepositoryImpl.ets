import {
  getGroupListApi,
  getGroupDetailApi,
  createGroupApi,
  updateGroupApi,
  getGroupMembersApi,
  inviteMembersApi,
  quitGroupApi,
  dissolveGroupApi,
  type GroupResponse,
  type GroupMemberResponse,
  type CreateGroupBody
} from '../api/GroupApi';
import { isApiSuccess } from '../../../../core/network/model/ApiResponse';
import type { Group, GroupMember } from '../../../../core/domain/model/Group';
import type { GroupListResult, GroupRepository } from '../../../../core/domain/repository/GroupRepository';

function mapGroupResponse(r: GroupResponse): Group {
  return {
    id: r.id,
    name: r.name,
    headImage: r.headImage,
    headImageThumb: r.headImageThumb,
    ownerId: r.ownerId,
    notice: r.notice,
    remarkGroupName: r.remarkGroupName,
    isDnd: r.isDnd ?? false,
    isTop: r.isTop ?? false,
    isMuted: r.isMuted ?? false,
    isAllMuted: r.isAllMuted ?? false,
    isAllowInvite: r.isAllowInvite ?? true,
    isAllowShareCard: r.isAllowShareCard ?? true,
    quit: r.quit ?? false,
    dissolve: r.dissolve ?? false,
    isBanned: false,
    reason: null,
    memberCount: r.memberCount ?? 0
  };
}

function mapGroupMemberResponse(r: GroupMemberResponse, groupId: number): GroupMember {
  return {
    groupId,
    userId: r.userId,
    nickName: r.nickName ?? '',
    headImage: r.headImage ?? null,
    remarkNickName: r.remarkNickName ?? null,
    isManager: r.isManager ?? false,
    isMuted: r.isMuted ?? false,
    online: r.online ?? false,
    quit: r.quit ?? false
  };
}

class GroupRepositoryImpl implements GroupRepository {
  async getGroupListResult(): Promise<GroupListResult> {
    try {
      const res = await getGroupListApi();
      if (isApiSuccess(res) && res.data && Array.isArray(res.data)) {
        const out: GroupListResult = { list: res.data.map(mapGroupResponse), errorMessage: null, code: res.code };
        return out;
      }
      const failed: GroupListResult = { list: [], errorMessage: res.message ?? '', code: res.code };
      return failed;
    } catch (e) {
      const msg = (e instanceof Error) ? e.message : '';
      const err: GroupListResult = { list: [], errorMessage: msg, code: 0 };
      return err;
    }
  }

  async getGroupList(): Promise<Group[]> {
    const r = await this.getGroupListResult();
    return r.list;
  }

  async getGroupDetail(groupId: number): Promise<Group | null> {
    try {
      const res = await getGroupDetailApi(groupId);
      if (isApiSuccess(res) && res.data) {
        return mapGroupResponse(res.data as GroupResponse);
      }
      return null;
    } catch {
      return null;
    }
  }

  async createGroup(name: string, notice?: string | null): Promise<Group | null> {
    const body: CreateGroupBody = { name: name, notice: notice ?? null };
    try {
      const res = await createGroupApi(body);
      if (isApiSuccess(res) && res.data) {
        return mapGroupResponse(res.data as GroupResponse);
      }
      return null;
    } catch {
      return null;
    }
  }

  async updateGroup(group: Group): Promise<boolean> {
    const body: GroupResponse = {
      id: group.id,
      name: group.name,
      headImage: group.headImage,
      headImageThumb: group.headImageThumb,
      ownerId: group.ownerId,
      notice: group.notice,
      remarkGroupName: group.remarkGroupName
    };
    try {
      const res = await updateGroupApi(body);
      return isApiSuccess(res);
    } catch {
      return false;
    }
  }

  async getGroupMembers(groupId: number): Promise<GroupMember[]> {
    try {
      const res = await getGroupMembersApi(groupId);
      if (isApiSuccess(res) && res.data && Array.isArray(res.data)) {
        return (res.data as GroupMemberResponse[]).map(r => mapGroupMemberResponse(r, groupId));
      }
      return [];
    } catch {
      return [];
    }
  }

  async inviteMembers(groupId: number, friendIds: number[]): Promise<boolean> {
    try {
      const res = await inviteMembersApi(groupId, friendIds);
      return isApiSuccess(res);
    } catch {
      return false;
    }
  }

  async quitGroup(groupId: number): Promise<boolean> {
    try {
      const res = await quitGroupApi(groupId);
      return isApiSuccess(res);
    } catch {
      return false;
    }
  }

  async dissolveGroup(groupId: number): Promise<boolean> {
    try {
      const res = await dissolveGroupApi(groupId);
      return isApiSuccess(res);
    } catch {
      return false;
    }
  }
}

export const groupRepository: GroupRepository = new GroupRepositoryImpl();
