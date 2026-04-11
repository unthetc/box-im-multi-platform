
import { httpGet, httpPost, httpPut, httpDelete, httpDeleteWithBody } from '../../../../core/network/HttpClient';
import type { ApiResponse } from '../../../../core/network/model/ApiResponse';
import type { GroupMember } from '../../../../core/domain/model/Group';

export interface GroupResponse {
  id: number;
  name: string;
  headImage: string | null;
  headImageThumb: string | null;
  ownerId: number;
  notice: string | null;
  remarkGroupName: string | null;
  isDnd?: boolean;
  isTop?: boolean;
  isMuted?: boolean;
  isAllMuted?: boolean;
  memberCount?: number;
  quit?: boolean;
  dissolve?: boolean;
  
  isAllowInvite?: boolean;
  isAllowShareCard?: boolean;
}

export interface GroupMemberResponse {
  groupId?: number;
  userId: number;
  nickName?: string | null;
  headImage?: string | null;
  remarkNickName?: string | null;
  isManager?: boolean;
  isMuted?: boolean;
  online?: boolean;
  quit?: boolean;
}

type JsonPrimitive = string | number | boolean | null | undefined;
type JsonRecord = Record<string, Object | JsonPrimitive>;

function normalizeGroupMember(raw: JsonRecord): GroupMemberResponse {
  const o: JsonRecord = raw;
  const num = (v: JsonPrimitive): number => {
    if (typeof v === 'number') return v;
    if (typeof v === 'string') {
      const n = parseInt(v, 10);
      return isNaN(n) ? 0 : n;
    }
    return 0;
  };
  const str = (v: JsonPrimitive): string => (typeof v === 'string' ? v : '');
  const bool = (v: JsonPrimitive): boolean => v === true || v === 1 || v === '1' || v === 'true';

  
  const nested = (o['user'] as Record<string, JsonPrimitive> | undefined)
    ?? (o['userInfo'] as Record<string, JsonPrimitive> | undefined)
    ?? (o['member'] as Record<string, JsonPrimitive> | undefined)
    ?? undefined;
  const pick = (k: string): JsonPrimitive => {
    const v = o[k] as JsonPrimitive;
    if (v !== undefined && v !== null && v !== '') return v;
    return nested ? (nested[k] as JsonPrimitive) : undefined;
  };

  const userId = num((pick('userId') ?? pick('user_id')) as JsonPrimitive);
  const nickName = str(
    (pick('nickName') ?? pick('nick_name') ?? pick('nickname')) as JsonPrimitive
    ?? (pick('groupNickName') ?? pick('group_nick_name') ?? pick('memberNickName') ?? pick('member_nick_name')) as JsonPrimitive
    ?? (pick('showNickName') ?? pick('show_nick_name') ?? pick('memberName') ?? pick('member_name')) as JsonPrimitive
    ?? (pick('nick') ?? pick('realName') ?? pick('real_name')) as JsonPrimitive
    ?? (pick('name') ?? pick('userName') ?? pick('user_name') ?? pick('username') ?? pick('showName') ?? pick('show_name')) as JsonPrimitive
  );
  const remarkNickName = str(
    (pick('remarkNickName') ?? pick('remark_nick_name') ?? pick('remarkNickname')) as JsonPrimitive
    ?? (pick('remark') ?? pick('remarkName') ?? pick('remark_name')) as JsonPrimitive
  );
  const headImage = str(
    (pick('headImage') ?? pick('head_image')) as JsonPrimitive
    ?? (pick('avatar') ?? pick('avatarUrl')) as JsonPrimitive
    ?? (pick('headImageThumb') ?? pick('head_image_thumb')) as JsonPrimitive
    ?? (pick('sendHeadImage') ?? pick('send_head_image')) as JsonPrimitive
  );

  return {
    groupId: num((pick('groupId') ?? pick('group_id')) as JsonPrimitive) || undefined,
    userId: userId,
    nickName: nickName.trim().length > 0 ? nickName : null,
    headImage: headImage.trim().length > 0 ? headImage : null,
    remarkNickName: remarkNickName.trim().length > 0 ? remarkNickName : null,
    isManager: bool((pick('isManager') ?? pick('is_manager')) as JsonPrimitive) || undefined,
    isMuted: bool((pick('isMuted') ?? pick('is_muted')) as JsonPrimitive) || undefined,
    online: bool(pick('online') as JsonPrimitive) || undefined,
    quit: bool(pick('quit') as JsonPrimitive) || undefined
  };
}


export function getGroupMemberDisplayName(m: GroupMemberResponse | GroupMember): string {
  const remark = (m.remarkNickName ?? '').trim();
  if (remark.length > 0) return remark;
  const nick = (m.nickName ?? '').trim();
  if (nick.length > 0) return nick;
  return m.userId > 0 ? String(m.userId) : '';
}

type AnyRecord = Record<string, Object | null | undefined>;

function normalizeGroupResponse(raw: AnyRecord): GroupResponse {
  const num = (v: Object | null | undefined): number => {
    if (typeof v === 'number') return v;
    if (typeof v === 'string') { const n = parseInt(v, 10); return isNaN(n) ? 0 : n; }
    return 0;
  };
  const optBool = (v: Object | null | undefined): boolean | undefined => {
    if (v === true || v === 1 || v === '1') return true;
    if (v === false || v === 0 || v === '0') return false;
    return undefined;
  };
  return {
    id: num(raw['id']),
    name: (raw['name'] as string) ?? '',
    headImage: (raw['headImage'] ?? raw['head_image'] ?? null) as string | null,
    headImageThumb: (raw['headImageThumb'] ?? raw['head_image_thumb'] ?? null) as string | null,
    ownerId: num(raw['ownerId'] ?? raw['owner_id']),
    notice: (raw['notice'] ?? null) as string | null,
    remarkGroupName: (raw['remarkGroupName'] ?? raw['remark_group_name'] ?? null) as string | null,
    isDnd: optBool(raw['isDnd'] ?? raw['is_dnd']),
    isTop: optBool(raw['isTop'] ?? raw['is_top']),
    isMuted: optBool(raw['isMuted'] ?? raw['is_muted']),
    isAllMuted: optBool(raw['isAllMuted'] ?? raw['is_all_muted']),
    memberCount: num(
      raw['memberCount'] ?? raw['member_count']
      ?? raw['headCount'] ?? raw['head_count']
      ?? raw['memberNum'] ?? raw['member_num']
      ?? raw['members'] ?? raw['members_count']
      ?? raw['userCount'] ?? raw['user_count']
    ),
    quit: optBool(raw['quit']),
    dissolve: optBool(raw['dissolve']),
    isAllowInvite: optBool(raw['isAllowInvite'] ?? raw['is_allow_invite']),
    isAllowShareCard: optBool(raw['isAllowShareCard'] ?? raw['is_allow_share_card'])
  };
}

export async function getGroupListApi(): Promise<ApiResponse<GroupResponse[]>> {
  const res = await httpGet<AnyRecord[]>('group/list');
  if (res.data != null && Array.isArray(res.data)) {
    return { code: res.code, message: res.message, data: res.data.map(normalizeGroupResponse) };
  }
  return { code: res.code, message: res.message, data: [] };
}


export async function getGroupDetailApi(groupId: number): Promise<ApiResponse<GroupResponse>> {
  const res = await httpGet<AnyRecord>('group/find/' + groupId);
  if (res.data != null) {
    return { code: res.code, message: res.message, data: normalizeGroupResponse(res.data as AnyRecord) };
  }
  return { code: res.code, message: res.message };
}

export interface CreateGroupBody {
  name: string;
  headImage?: string | null;
  headImageThumb?: string | null;
  notice?: string | null;
}


export async function createGroupApi(body: CreateGroupBody): Promise<ApiResponse<GroupResponse>> {
  return httpPost<GroupResponse>('group/create', body);
}


export async function updateGroupApi(body: GroupResponse): Promise<ApiResponse<GroupResponse>> {
  return httpPut<GroupResponse>('group/modify', body);
}


export async function getGroupMembersApi(groupId: number): Promise<ApiResponse<GroupMemberResponse[]>> {
  const res = await httpGet<JsonRecord[]>('group/members/' + groupId);
  if (res.data != null) {
    const list: JsonRecord[] = res.data;
    const out: GroupMemberResponse[] = [];
    for (let i = 0; i < list.length; i++) {
      out.push(normalizeGroupMember(list[i]));
    }
    return { code: res.code, message: res.message, data: out };
  }
  return { code: res.code, message: res.message, data: [] };
}

interface IInviteMembersBody {
  groupId: number;
  friendIds: number[];
}
interface IGroupTopBody {
  groupId: number;
  isTop: boolean;
}
interface IGroupDndBody {
  groupId: number;
  isDnd: boolean;
}
interface IGroupAllMuteBody {
  groupId: number;
  isMuted: boolean;
}
interface IGroupMuteMembersBody {
  groupId: number;
  userIds: number[];
  isMuted: boolean;
}
interface IAllowInviteBody {
  groupId: number;
  isAllow: boolean;
}
interface IAllowShareCardBody {
  groupId: number;
  isAllow: boolean;
}


export async function inviteMembersApi(groupId: number, friendIds: number[]): Promise<ApiResponse<object>> {
  const body: IInviteMembersBody = { groupId: groupId, friendIds: friendIds };
  return httpPost<object>('group/invite', body);
}


export async function setGroupTopApi(groupId: number, isTop: boolean): Promise<ApiResponse<object>> {
  const body: IGroupTopBody = { groupId: groupId, isTop: isTop };
  return httpPut<object>('group/top', body);
}


export async function setGroupDndApi(groupId: number, isDnd: boolean): Promise<ApiResponse<object>> {
  const body: IGroupDndBody = { groupId: groupId, isDnd: isDnd };
  return httpPut<object>('group/dnd', body);
}


export async function setGroupAllMutedApi(groupId: number, isMuted: boolean): Promise<ApiResponse<object>> {
  const body: IGroupAllMuteBody = { groupId: groupId, isMuted: isMuted };
  return httpPut<object>('group/muted', body);
}


export async function setGroupMembersMutedApi(groupId: number, userIds: number[], isMuted: boolean): Promise<ApiResponse<object>> {
  const body: IGroupMuteMembersBody = { groupId: groupId, userIds: userIds, isMuted: isMuted };
  return httpPut<object>('group/members/muted', body);
}


export async function setGroupAllowInviteApi(groupId: number, isAllow: boolean): Promise<ApiResponse<object>> {
  const body: IAllowInviteBody = { groupId: groupId, isAllow: isAllow };
  return httpPut<object>('group/allowInvite', body);
}


export async function setGroupAllowShareCardApi(groupId: number, isAllow: boolean): Promise<ApiResponse<object>> {
  const body: IAllowShareCardBody = { groupId: groupId, isAllow: isAllow };
  return httpPut<object>('group/allowShareCard', body);
}


export interface BizTokenDto {
  token: string;
  type: number;
  expiredIn?: number | null;
}


export async function generateGroupQrcodeTokenApi(groupId: number): Promise<ApiResponse<BizTokenDto>> {
  return httpGet<BizTokenDto>('group/qrcode/token/' + groupId);
}

interface IManagerRequestBody {
  groupId: number;
  userIds: number[];
}


export async function addGroupManagersApi(groupId: number, userIds: number[]): Promise<ApiResponse<object>> {
  const body: IManagerRequestBody = { groupId: groupId, userIds: userIds };
  return httpPost<object>('group/manager/add', body);
}


export async function removeGroupManagersApi(groupId: number, userIds: number[]): Promise<ApiResponse<object>> {
  const body: IManagerRequestBody = { groupId: groupId, userIds: userIds };
  return httpDeleteWithBody<object>('group/manager/remove', body);
}


export async function quitGroupApi(groupId: number): Promise<ApiResponse<object>> {
  return httpDelete<object>(`group/quit/${groupId}`);
}


export async function dissolveGroupApi(groupId: number): Promise<ApiResponse<object>> {
  return httpDelete<object>(`group/delete/${groupId}`);
}
