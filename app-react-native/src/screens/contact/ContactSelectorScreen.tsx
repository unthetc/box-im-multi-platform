import React, { useCallback, useMemo, useRef, useState } from 'react';
import {
  FlatList,
  KeyboardAvoidingView,
  Platform,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useNavigation, useRoute } from '@react-navigation/native';
import type { RouteProp } from '@react-navigation/native';
import type { NativeStackNavigationProp } from '@react-navigation/native-stack';
import { useTranslation } from 'react-i18next';
import { pinyin } from 'pinyin-pro';
import { NavHeader } from '../../components/common/NavHeader';
import { AvatarWithOnlineDot } from '../../components/common/AvatarWithOnlineDot';
import { colors } from '../../theme/colors';
import { IconFontFallback } from '../../components/common/IconFont';
import { ThemedTextInput } from '../../components/common/ThemedTextInput';
import {
  getChatId,
  insertMessage,
  moveChatToTop,
  openChat,
  selectFriendById,
  selectFriends,
  selectGroupById,
  selectChats,
  updateMessage,
  useAppDispatch,
  useAppSelector,
} from '../../store';
import type { ChatStackParamList } from '../../navigation/types';
import type { Chat, Message } from '../../types';
import { MESSAGE_STATUS, MESSAGE_TYPE } from '../../constants/enums';
import * as messageApi from '../../services/api/message';
import * as groupApi from '../../services/api/group';
import * as chatDb from '../../services/database/chatDb';
import { Toast } from '../../components/common/Toast';
import {
  getForwardMessages,
  getForwardSelectorKind,
  clearForwardMessages,
} from '../../services/forwardState';

type Route = RouteProp<ChatStackParamList, 'ContactSelector'>;
type Nav = NativeStackNavigationProp<ChatStackParamList, 'ContactSelector'>;

type SelectorType = 'share_group' | 'share_user' | 'forward_message';

interface ContactItem {
  userId: number;
  headImage: string | null;
  showName: string;
}

type GroupRow = { id: number; showName: string; headImage: string | null };

type Row =
  | { key: string; kind: 'header'; title: string }
  | { key: string; kind: 'contact'; contact: ContactItem }
  | { key: string; kind: 'group'; group: GroupRow };

export function ContactSelectorScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const route = useRoute<Route>();
  const navigation = useNavigation<Nav>();
  const dispatch = useAppDispatch();

  const { type, targetId } = route.params;
  const selectorType = type as SelectorType;

  const user = useAppSelector(s => s.auth.user);
  const friends = useAppSelector(selectFriends);
  const chats = useAppSelector(selectChats);

  const forwardGroupRows: GroupRow[] = useMemo(() => {
    if (selectorType !== 'forward_message') return [];
    const map = new Map<number, GroupRow>();
    chats
      .filter(c => c.type === 'GROUP')
      .sort((a, b) => (b.lastSendTime ?? 0) - (a.lastSendTime ?? 0))
      .forEach(c => {
        if (!map.has(c.targetId)) {
          map.set(c.targetId, {
            id: c.targetId,
            showName: c.showName || String(c.targetId),
            headImage: c.headImage ?? null,
          });
        }
      });
    return Array.from(map.values());
  }, [chats, selectorType]);
  const shareUser = useAppSelector(selectFriendById(targetId));
  const shareGroup = useAppSelector(selectGroupById(targetId));

  const [showSearch, setShowSearch] = useState(false);
  const [searchText, setSearchText] = useState('');
  const [selectedIds, setSelectedIds] = useState<Set<number>>(new Set());
  const [selectedGroupIds, setSelectedGroupIds] = useState<Set<number>>(
    new Set(),
  );

  const listRef = useRef<FlatList<Row> | null>(null);

  const activeFriends = useMemo(
    () => friends.filter(f => !f.deleted),
    [friends],
  );

  const allContacts: ContactItem[] = useMemo(
    () =>
      activeFriends.map(f => {
        const showName =
          f.remarkNickName || f.nickName || f.userName || String(f.id);
        return {
          userId: f.id,
          headImage: f.headImage ?? null,
          showName,
        };
      }),
    [activeFriends],
  );

  const recentContacts: ContactItem[] = useMemo(() => {
    const map = new Map<number, ContactItem>();
    chats
      .filter(c => c.type === 'PRIVATE')
      .sort((a, b) => (b.lastSendTime ?? 0) - (a.lastSendTime ?? 0))
      .forEach(c => {
        const uid = c.targetId;
        if (!uid || map.has(uid)) return;
        const inFriends = allContacts.find(it => it.userId === uid);
        if (!inFriends) return;
        map.set(uid, {
          userId: uid,
          headImage: c.headImage ?? inFriends.headImage,
          showName: c.showName || inFriends.showName,
        });
      });
    return Array.from(map.values()).slice(0, 50);
  }, [allContacts, chats]);

  const keyword = searchText.trim().toLowerCase();

  const filteredRecent = useMemo(
    () =>
      !keyword
        ? recentContacts
        : recentContacts.filter(c =>
            c.showName.toLowerCase().includes(keyword),
          ),
    [keyword, recentContacts],
  );

  const filteredAll = useMemo(
    () =>
      !keyword
        ? allContacts
        : allContacts.filter(c =>
            c.showName.toLowerCase().includes(keyword),
          ),
    [allContacts, keyword],
  );

  const recentIds = useMemo(
    () => new Set(filteredRecent.map(c => c.userId)),
    [filteredRecent],
  );

  const contactsForGrouping = useMemo(
    () => filteredAll.filter(c => !recentIds.has(c.userId)),
    [filteredAll, recentIds],
  );

  const getFirstLetter = (name: string): string => {
    const s = (name || '').trim();
    if (!s) return '#';
    const first = s.charAt(0);
    if (first >= 'a' && first <= 'z') return first.toUpperCase();
    if (first >= 'A' && first <= 'Z') return first;
    if (first >= '0' && first <= '9') return '#';
    try {
      const py = pinyin(first, { toneType: 'none', pattern: 'first' });
      const letter =
        typeof py === 'string' && py.length > 0 ? py[0].toUpperCase() : '';
      return /^[A-Z]$/.test(letter) ? letter : '#';
    } catch {
      return '#';
    }
  };

  const { rows, indexLetters, indexPositions } = useMemo(() => {
    const groups: Record<string, ContactItem[]> = {};
    contactsForGrouping.forEach(c => {
      const letter = getFirstLetter(c.showName);
      if (!groups[letter]) groups[letter] = [];
      groups[letter].push(c);
    });

    const letters = Object.keys(groups).sort((a, b) => {
      if (a === '#') return 1;
      if (b === '#') return -1;
      return a.localeCompare(b);
    });

    const data: Row[] = [];
    const positions: Record<string, number> = {};

    if (filteredRecent.length > 0) {
      const title = t('contactSelector.recent');
      positions[title] = data.length;
      data.push({ key: `header-${title}`, kind: 'header', title });
      filteredRecent.forEach(c => {
        data.push({ key: `recent-${c.userId}`, kind: 'contact', contact: c });
      });
    }

    letters.forEach(letter => {
      positions[letter] = data.length;
      data.push({ key: `header-${letter}`, kind: 'header', title: letter });
      groups[letter]
        .slice()
        .sort((a, b) => a.showName.localeCompare(b.showName))
        .forEach(c => {
          data.push({
            key: `c-${letter}-${c.userId}`,
            kind: 'contact',
            contact: c,
          });
        });
    });

    return { rows: data, indexLetters: letters, indexPositions: positions };
  }, [contactsForGrouping, filteredRecent, t]);

  const rowsWithGroups = useMemo((): Row[] => {
    if (forwardGroupRows.length === 0) return rows;
    const extra: Row[] = [
      {
        key: 'header-groups',
        kind: 'header',
        title: t('contactSelector.groups'),
      },
      ...forwardGroupRows.map(g => ({
        key: `group-${g.id}`,
        kind: 'group' as const,
        group: g,
      })),
    ];
    return [...extra, ...rows];
  }, [rows, forwardGroupRows, t]);

  const selectedList = useMemo(
    () =>
      allContacts.filter(c => selectedIds.has(c.userId)).sort((a, b) =>
        a.showName.localeCompare(b.showName),
      ),
    [allContacts, selectedIds],
  );

  const toggleSelect = (userId: number) => {
    setSelectedIds(prev => {
      const next = new Set(prev);
      if (next.has(userId)) next.delete(userId);
      else next.add(userId);
      return next;
    });
  };

  const toggleSelectGroup = (groupId: number) => {
    setSelectedGroupIds(prev => {
      const next = new Set(prev);
      if (next.has(groupId)) next.delete(groupId);
      else next.add(groupId);
      return next;
    });
  };

  const title = useMemo(() => {
    switch (selectorType) {
      case 'share_group':
        return t('contactSelector.titleShareGroup');
      case 'forward_message':
        return t('contactSelector.titleForward');
      case 'share_user':
      default:
        return t('contactSelector.titleSelect');
    }
  }, [selectorType, t]);

  const sendOnePrivate = useCallback(
    async (options: { recvId: number; type: number; content: string }) => {
      if (!user) return false;
      const { recvId, type: msgType, content } = options;
      const friend = allContacts.find(c => c.userId === recvId);
      const chatInfo = { type: 'PRIVATE' as Chat['type'], targetId: recvId };
      dispatch(
        openChat({
          ...chatInfo,
          showName: friend?.showName || String(recvId),
          headImage: friend?.headImage ?? null,
          isDnd: false,
          isTop: false,
        }),
      );
      const chatId = getChatId('PRIVATE', recvId);
      const tmpId = `tmp_${Date.now()}_${Math.random()
        .toString(36)
        .slice(2, 8)}`;
      const tmpMessage: Message = {
        id: 0,
        chatId,
        tmpId,
        sendId: user.id,
        type: msgType,
        content,
        sendTime: Date.now(),
        status: MESSAGE_STATUS.SENDING,
        selfSend: true,
      };
      dispatch(
        insertMessage({
          message: tmpMessage,
          chatInfo,
          options: { currentUserId: user.id },
        }),
      );
      dispatch(moveChatToTop(chatInfo));
      await chatDb.insertMessages(user.id, chatId, [tmpMessage]).catch(() => {});

      const res = await messageApi.sendPrivateMessage({
        recvId,
        type: msgType,
        content,
      });
      if (res.code === 200 && res.data) {
        const d = res.data as messageApi.SendMessageResult;
        const changes = { tmpId, id: d.id, status: d.status };
        dispatch(updateMessage({ chatInfo, changes }));
        await chatDb
          .updateMessage(
            user.id,
            chatId,
            chatDb.getMessageKey({ tmpId, id: 0 }),
            changes,
          )
          .catch(() => {});
        return true;
      }
      dispatch(
        updateMessage({
          chatInfo,
          changes: { tmpId, status: MESSAGE_STATUS.FAILED },
        }),
      );
      return false;
    },
    [allContacts, dispatch, user],
  );

  const sendOneGroup = useCallback(
    async (options: { groupId: number; type: number; content: string }) => {
      if (!user) return false;
      const { groupId, type: msgType, content } = options;
      const chatInfo = { type: 'GROUP' as Chat['type'], targetId: groupId };
      const g = chats.find(c => c.type === 'GROUP' && c.targetId === groupId);
      dispatch(
        openChat({
          ...chatInfo,
          showName: g?.showName || String(groupId),
          headImage: g?.headImage ?? null,
          isDnd: g?.isDnd ?? false,
          isTop: g?.isTop ?? false,
        }),
      );
      const chatId = getChatId('GROUP', groupId);
      const tmpId = `tmp_${Date.now()}_${Math.random()
        .toString(36)
        .slice(2, 8)}`;
      const tmpMessage: Message = {
        id: 0,
        chatId,
        tmpId,
        sendId: user.id,
        type: msgType,
        content,
        sendTime: Date.now(),
        status: MESSAGE_STATUS.SENDING,
        selfSend: true,
      };
      dispatch(
        insertMessage({
          message: tmpMessage,
          chatInfo,
          options: { currentUserId: user.id },
        }),
      );
      dispatch(moveChatToTop(chatInfo));
      await chatDb.insertMessages(user.id, chatId, [tmpMessage]).catch(() => {});

      const res = await messageApi.sendGroupMessage({
        groupId,
        type: msgType,
        content,
      });
      if (res.code === 200 && res.data) {
        const d = res.data as messageApi.SendMessageResult;
        const changes = { tmpId, id: d.id, status: d.status };
        dispatch(updateMessage({ chatInfo, changes }));
        await chatDb
          .updateMessage(
            user.id,
            chatId,
            chatDb.getMessageKey({ tmpId, id: 0 }),
            changes,
          )
          .catch(() => {});
        return true;
      }
      dispatch(
        updateMessage({
          chatInfo,
          changes: { tmpId, status: MESSAGE_STATUS.FAILED },
        }),
      );
      return false;
    },
    [chats, dispatch, user],
  );

  const onConfirm = useCallback(async () => {
    const ids = Array.from(selectedIds);
    const gids = Array.from(selectedGroupIds);
    if (!user || (ids.length === 0 && gids.length === 0)) return;

    try {
      let success = 0;
      let fail = 0;

      if (selectorType === 'share_user') {
        const cardUserId = targetId;
        const cardFriend = shareUser;
        const cardName =
          cardFriend?.remarkNickName ||
          cardFriend?.nickName ||
          cardFriend?.userName ||
          String(cardUserId);
        const card = {
          userId: cardUserId,
          nickName: cardName,
          headImage: cardFriend?.headImage ?? null,
        };
        const content = JSON.stringify(card);

        for (const uid of ids) {
          const ok = await sendOnePrivate({
            recvId: uid,
            type: MESSAGE_TYPE.USER_CARD,
            content,
          });
          if (ok) success++;
          else fail++;
        }
      } else if (selectorType === 'share_group') {
        const g = shareGroup;
        if (!g) {
          Toast.show(t('common.failed'), { type: 'error' });
          return;
        }
        const tokenRes = await groupApi.generateGroupCardToken(g.id);
        if (tokenRes.code !== 200 || !tokenRes.data?.token) {
          Toast.show(t('common.failed'), { type: 'error' });
          return;
        }
        const td = tokenRes.data;
        const typeNum = typeof td.type === 'number' ? td.type : 0;
        const expiredInVal =
          td.expiredIn !== undefined && td.expiredIn !== null
            ? td.expiredIn
            : null;
        const card = {
          groupId: g.id,
          groupName: g.remarkGroupName || g.name,
          headImage: g.headImage ?? '',
          token: {
            token: td.token,
            type: typeNum,
            expiredIn: expiredInVal,
          },
        };
        const content = JSON.stringify(card);

        for (const uid of ids) {
          const ok = await sendOnePrivate({
            recvId: uid,
            type: MESSAGE_TYPE.GROUP_CARD,
            content,
          });
          if (ok) success++;
          else fail++;
        }
      } else if (selectorType === 'forward_message') {
        const forwards = getForwardMessages();
        if (!forwards || forwards.length === 0) {
          Toast.show(t('chat.box.noMessage'), { type: 'info' });
          return;
        }
        const mergeKind = getForwardSelectorKind() === 'merge_forward';
        if (mergeKind) {
          const one = forwards[0];
          for (const uid of ids) {
            const ok = await sendOnePrivate({
              recvId: uid,
              type: one.type,
              content: one.content,
            });
            if (ok) success++;
            else fail++;
          }
          for (const gid of gids) {
            const ok = await sendOneGroup({
              groupId: gid,
              type: one.type,
              content: one.content,
            });
            if (ok) success++;
            else fail++;
          }
        } else {
          for (const uid of ids) {
            for (const item of forwards) {
              const ok = await sendOnePrivate({
                recvId: uid,
                type: item.type,
                content: item.content,
              });
              if (ok) success++;
              else fail++;
            }
          }
          for (const gid of gids) {
            for (const item of forwards) {
              const ok = await sendOneGroup({
                groupId: gid,
                type: item.type,
                content: item.content,
              });
              if (ok) success++;
              else fail++;
            }
          }
        }
        clearForwardMessages();
      }

      const msg =
        fail === 0
          ? t('contactSelector.shareSuccess')
          : t('contactSelector.shareResult', { s: success, f: fail });
      Toast.show(msg, { type: fail === 0 ? 'success' : 'info' });
      navigation.goBack();
    } catch {
      Toast.show(t('common.sendFailed'), { type: 'error' });
    }
  }, [
    navigation,
    selectedIds,
    selectorType,
    sendOnePrivate,
    shareGroup,
    shareUser,
    t,
    targetId,
    user,
    selectedGroupIds,
    sendOneGroup,
  ]);

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
    >
      <NavHeader
        title={title}
        onBack={() => navigation.goBack()}
        rightElement={
          <View style={styles.headerActions}>
            <TouchableOpacity
              style={styles.iconBtn}
              onPress={() => {
                setShowSearch(v => !v);
                if (showSearch) setSearchText('');
              }}
            >
              {showSearch ? (
                <Text style={styles.iconText}>×</Text>
              ) : (
                <IconFontFallback
                  name="search-small"
                  size={22}
                  color={colors.text}
                />
              )}
            </TouchableOpacity>
            {(selectedIds.size > 0 || selectedGroupIds.size > 0) && (
              <TouchableOpacity style={styles.confirmBtn} onPress={onConfirm}>
                <Text style={styles.confirmText}>
                  {t('common.confirmWithCount', {
                    count: selectedIds.size + selectedGroupIds.size,
                  })}
                </Text>
              </TouchableOpacity>
            )}
          </View>
        }
      />
      {showSearch && (
        <View style={styles.searchBar}>
          <ThemedTextInput
            variant="search"
            style={styles.searchInput}
            value={searchText}
            onChangeText={setSearchText}
            placeholder={t('contactSelector.searchPlaceholder')}
            autoFocus
          />
        </View>
      )}
      {selectedList.length > 0 && (
        <View style={styles.selectedBar}>
          <FlatList
            data={selectedList}
            horizontal
            keyExtractor={item => `sel-${item.userId}`}
            renderItem={({ item }) => (
              <TouchableOpacity
                style={styles.selectedItem}
                onPress={() => toggleSelect(item.userId)}
              >
                <AvatarWithOnlineDot
                  size={32}
                  radius={16}
                  uri={item.headImage}
                  name={item.showName}
                  iconName="tab-mine"
                />
                <Text style={styles.selectedName} numberOfLines={1}>
                  {item.showName}
                </Text>
              </TouchableOpacity>
            )}
          />
        </View>
      )}
      <View style={{ flex: 1, paddingBottom: insets.bottom }}>
        <FlatList
          ref={ref => {
            listRef.current = ref;
          }}
          data={rowsWithGroups}
          keyExtractor={item => item.key}
          renderItem={({ item }) =>
            item.kind === 'header' ? (
              <View style={styles.sectionHeader}>
                <Text style={styles.sectionText}>{item.title}</Text>
              </View>
            ) : item.kind === 'group' ? (
              <TouchableOpacity
                style={styles.row}
                activeOpacity={0.7}
                onPress={() => toggleSelectGroup(item.group.id)}
              >
                <AvatarWithOnlineDot
                  size={44}
                  radius={8}
                  uri={item.group.headImage}
                  name={item.group.showName}
                  iconName="tab-mine"
                  style={styles.avatar}
                  showOnline={false}
                  online={false}
                />
                <Text style={styles.name} numberOfLines={1}>
                  {item.group.showName}
                </Text>
                <Text style={styles.checkbox}>
                  {selectedGroupIds.has(item.group.id) ? '✔' : ''}
                </Text>
              </TouchableOpacity>
            ) : (
              <TouchableOpacity
                style={styles.row}
                activeOpacity={0.7}
                onPress={() => toggleSelect(item.contact.userId)}
              >
                <AvatarWithOnlineDot
                  size={44}
                  radius={8}
                  uri={item.contact.headImage}
                  name={item.contact.showName}
                  iconName="tab-mine"
                  style={styles.avatar}
                  showOnline={false}
                  online={false}
                />
                <Text style={styles.name} numberOfLines={1}>
                  {item.contact.showName}
                </Text>
                <Text style={styles.checkbox}>
                  {selectedIds.has(item.contact.userId) ? '✔' : ''}
                </Text>
              </TouchableOpacity>
            )
          }
        />
        {indexLetters.length > 0 && (
          <View style={styles.indexBar}>
            {indexLetters.map(letter => (
              <TouchableOpacity
                key={letter}
                style={styles.indexItem}
                activeOpacity={0.6}
                onPress={() => {
                  const pos = indexPositions[letter];
                  if (pos != null) {
                    listRef.current?.scrollToIndex({
                      index: pos,
                      animated: true,
                    });
                  }
                }}
              >
                <Text style={styles.indexText}>{letter}</Text>
              </TouchableOpacity>
            ))}
          </View>
        )}
      </View>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  headerActions: { flexDirection: 'row', alignItems: 'center' },
  iconBtn: { paddingHorizontal: 8, paddingVertical: 4 },
  iconText: { fontSize: 18, color: colors.text },
  confirmBtn: {
    marginLeft: 8,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 14,
    backgroundColor: colors.primary + '18',
  },
  confirmText: { fontSize: 14, color: colors.primary },
  searchBar: {
    paddingHorizontal: 12,
    paddingVertical: 8,
    backgroundColor: colors.card,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  searchInput: {
    height: 36,
    paddingHorizontal: 12,
    paddingVertical: 0,
    backgroundColor: colors.background,
    borderRadius: 18,
    fontSize: 15,
    color: colors.text,
  },
  selectedBar: {
    paddingVertical: 8,
    paddingHorizontal: 12,
    backgroundColor: colors.card,
  },
  selectedItem: { alignItems: 'center', marginRight: 12 },
  selectedName: {
    marginTop: 4,
    fontSize: 11,
    color: colors.textSecondary,
    maxWidth: 64,
  },
  sectionHeader: {
    paddingHorizontal: 12,
    paddingVertical: 4,
    backgroundColor: colors.border,
  },
  sectionText: { fontSize: 12, color: colors.textSecondary },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 12,
    paddingVertical: 10,
    backgroundColor: colors.card,
  },
  avatar: { marginRight: 12 },
  name: { flex: 1, fontSize: 16, color: colors.text },
  checkbox: {
    fontSize: 16,
    width: 24,
    textAlign: 'right',
    color: colors.primary,
  },
  indexBar: {
    position: 'absolute',
    right: 4,
    top: 80,
    bottom: 40,
    justifyContent: 'center',
    alignItems: 'center',
  },
  indexItem: { paddingVertical: 2, paddingHorizontal: 2 },
  indexText: { fontSize: 11, color: colors.textSecondary },
});

