export { store } from './store';
export type { RootState, AppDispatch } from './store';
export { useAppDispatch, useAppSelector } from './hooks';

export {
  loadStoredAuth,
  login,
  completeLogin,
  logout,
  setUser,
  registerUnauthorizedHandler,
} from './authSlice';
export type { LoginInfo } from './authSlice';

export {
  getChatId,
  findMessageInChat,
  loadFromStorage,
  saveToStorage,
  reconcileChatsWithContacts,
  setChats,
  setLoading,
  setTotalUnreadCount,
  setPrivateMsgMaxId,
  setGroupMsgMaxId,
  setSystemMsgSeqNo,
  updateChat,
  openChat,
  insertMessage,
  updateMessage,
  removeMessage,
  removeChat,
  clearChatMessages,
  resetUnreadCount,
  resetAtMessage,
  moveChatToTop,
  clearChat,
  selectChats,
  selectTotalUnreadCount,
  selectLoading,
  selectPrivateMsgMaxId,
  selectGroupMsgMaxId,
  selectSystemMsgSeqNo,
  selectChatByInfo,
  selectChatById,
  syncChatFromFriend,
  syncChatFromGroup,
} from './chatSlice';

export {
  loadFriends,
  loadRequests,
  setFriends,
  setRequests,
  addFriend,
  removeFriend,
  updateFriend,
  addRequest,
  removeRequest,
  clearFriend,
  selectFriends,
  selectRequests,
  selectFriendById,
} from './friendSlice';

import type { RootState as RS } from './store';

// 好友请求未读角标数量：只统计「我收到的」请求
export const selectFriendRequestCount = (state: RS) => {
  const userId = state.auth.user?.id;
  if (!userId) return 0;
  return state.friend.requests.filter((r) => r.recvId === userId).length;
};

export {
  loadGroups,
  setGroups,
  addGroup,
  removeGroup,
  updateGroup,
  clearGroup,
  selectGroups,
  selectGroupById,
} from './groupSlice';

export { loadSystemConfig, setSystemConfig } from './systemSlice';
export const selectSystemConfig = (state: RS) => state.system.config;
export const selectSystemConfigLoaded = (state: RS) => state.system.loaded;

export { InitData } from './InitData';

export type { UserInfo } from '../types/api';
