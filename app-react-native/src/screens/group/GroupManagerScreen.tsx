import React, { useMemo, useState } from 'react';
import {
  FlatList,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import {
  useRoute,
  useNavigation,
  useFocusEffect,
} from '@react-navigation/native';
import type { RouteProp } from '@react-navigation/native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useTranslation } from 'react-i18next';
import { NavHeader } from '../../components/common/NavHeader';
import {
  MemberListRow,
  type CommonMemberItem,
} from '../../components/common/MemberListRow';
import {
  BaseMemberSelectorModal,
  type MemberSelectorItem,
} from '../../components/member';
import { ConfirmModal } from '../../components/common/ConfirmModal';
import { Toast } from '../../components/common/Toast';
import { colors } from '../../theme/colors';
import type { GroupMember } from '../../types';
import type { GroupStackParamList } from '../../navigation/types';
import { resolveAvatarUrl } from '../../utils';
import { selectGroupById, useAppSelector } from '../../store';
import * as groupApi from '../../services/api/group';

type Route = RouteProp<GroupStackParamList, 'GroupManager'>;

function toCommonMemberItem(
  member: GroupMember,
  t: (key: string, options?: any) => string,
): CommonMemberItem {
  return {
    id: member.userId,
    displayName:
      member.showNickName ||
      member.remarkGroupNickName ||
      member.remarkNickName ||
      member.nickName ||
      t('common.userWithId', { id: member.userId }),
    avatarUrl: resolveAvatarUrl(member.headImage),
    isOwner: member.isOwner,
    isManager: member.isManager,
    isMuted: member.isMuted,
  };
}

export function GroupManagerScreen() {
  const { t } = useTranslation();
  const route = useRoute<Route>();
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();
  const { groupId } = route.params;
  const group = useAppSelector(selectGroupById(groupId));
  const [members, setMembers] = useState<GroupMember[]>([]);
  const [selectorVisible, setSelectorVisible] = useState(false);

  const loadMembers = React.useCallback(async () => {
    const res = await groupApi.getGroupMembers(groupId);
    if (res.code === 200 && res.data) {
      setMembers((res.data as GroupMember[]).filter(item => !item.quit));
    }
  }, [groupId]);

  useFocusEffect(
    React.useCallback(() => {
      loadMembers();
    }, [loadMembers]),
  );

  const ownerId =
    group?.ownerId ?? members.find(member => member.isOwner)?.userId ?? 0;
  const ownerMember = members.find(member => member.userId === ownerId);
  const managerMembers = useMemo(
    () =>
      members.filter(member => member.isManager && member.userId !== ownerId),
    [members, ownerId],
  );

  const selectorItems = useMemo((): MemberSelectorItem[] => {
    return members
      .filter(member => member.userId !== ownerId)
      .map(member => ({
        id: member.userId,
        displayName:
          member.showNickName ||
          member.remarkGroupNickName ||
          member.remarkNickName ||
          member.nickName ||
          t('common.userWithId', { id: member.userId }),
        avatarUrl: resolveAvatarUrl(member.headImage),
        isOwner: member.isOwner,
        isManager: member.isManager,
        locked: member.isManager === true,
      }));
  }, [members, ownerId, t]);

  const onAddManagers = async (selectedIds: number[]) => {
    const managerIdSet = new Set(managerMembers.map(item => item.userId));
    const addIds = selectedIds.filter(id => !managerIdSet.has(id));
    if (addIds.length === 0) {
      setSelectorVisible(false);
      return;
    }
    const res = await groupApi.addManagers(groupId, addIds);
    if (res.code === 200) {
      setMembers(prev =>
        prev.map(member =>
          addIds.includes(member.userId)
            ? { ...member, isManager: true }
            : member,
        ),
      );
      Toast.show(t('group.manager.addSuccess', { count: addIds.length }), {
        type: 'success',
      });
    } else {
      Toast.show(res.message ?? t('common.operationFailed'), { type: 'error' });
    }
    setSelectorVisible(false);
  };

  const onRemoveManager = (member: GroupMember) => {
    const name =
      member.showNickName ||
      member.remarkGroupNickName ||
      member.remarkNickName ||
      member.nickName ||
      t('common.userWithId', { id: member.userId });
    ConfirmModal.show({
      title: t('group.manager.removeTitle'),
      message: t('group.manager.removeConfirm', { name }),
      cancelText: t('common.cancel'),
      confirmText: t('group.manager.remove'),
      danger: true,
      onConfirm: async () => {
        const res = await groupApi.removeManagers(groupId, [member.userId]);
        if (res.code === 200) {
          setMembers(prev =>
            prev.map(item =>
              item.userId === member.userId
                ? { ...item, isManager: false }
                : item,
            ),
          );
          Toast.show(t('group.manager.removeSuccess', { name }), {
            type: 'success',
          });
        } else {
          Toast.show(res.message ?? t('common.operationFailed'), {
            type: 'error',
          });
        }
      },
    });
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('group.manager.title')}
        onBack={() => navigation.goBack()}
      />
      <FlatList
        data={managerMembers}
        keyExtractor={item => `${item.groupId}-${item.userId}`}
        contentContainerStyle={{ paddingBottom: insets.bottom + 12 }}
        ListHeaderComponent={
          <>
            <Text style={styles.sectionTitle}>
              {t('group.manager.ownerSection')}
            </Text>
            {ownerMember ? (
              <MemberListRow item={toCommonMemberItem(ownerMember, t)} />
            ) : (
              <Text style={styles.emptyText}>{t('group.manager.empty')}</Text>
            )}
            <Text style={styles.sectionTitle}>
              {t('group.manager.managerSection', {
                count: managerMembers.length,
              })}
            </Text>
            {managerMembers.length === 0 ? (
              <Text style={styles.emptyText}>{t('group.manager.empty')}</Text>
            ) : null}
          </>
        }
        renderItem={({ item }) => (
          <MemberListRow
            item={toCommonMemberItem(item, t)}
            rightElement={
              <TouchableOpacity
                onPress={() => onRemoveManager(item)}
                style={styles.removeBtn}
              >
                <Text style={styles.removeBtnText}>
                  {t('group.manager.remove')}
                </Text>
              </TouchableOpacity>
            }
          />
        )}
        ListFooterComponent={
          <TouchableOpacity
            style={styles.addBar}
            onPress={() => setSelectorVisible(true)}
          >
            <Text style={styles.addBarText}>{t('group.manager.add')}</Text>
          </TouchableOpacity>
        }
      />
      <BaseMemberSelectorModal
        visible={selectorVisible}
        title={t('group.manager.add')}
        mode="VIEW_ALL"
        items={selectorItems}
        initialSelected={managerMembers.map(item => item.userId)}
        searchPlaceholder={t('group.members.search')}
        onClose={() => setSelectorVisible(false)}
        onConfirm={onAddManagers}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  sectionTitle: {
    paddingHorizontal: 16,
    paddingTop: 14,
    paddingBottom: 8,
    color: colors.textSecondary,
    fontSize: 13,
    backgroundColor: colors.background,
  },
  emptyText: {
    paddingHorizontal: 16,
    paddingVertical: 12,
    color: colors.textSecondary,
    backgroundColor: colors.card,
  },
  removeBtn: {
    paddingHorizontal: 8,
    paddingVertical: 4,
  },
  removeBtnText: {
    color: colors.danger,
    fontSize: 14,
  },
  addBar: {
    marginTop: 12,
    backgroundColor: colors.card,
    paddingVertical: 14,
    alignItems: 'center',
  },
  addBarText: {
    color: colors.primary,
    fontSize: 16,
    fontWeight: '600',
  },
});
