export type RootStackParamList = {
  Main: undefined;
  Login: undefined;
  Register: undefined;
  ResetPassword: undefined;
  ChatBox: { chatId: string; type: string; targetId: number; targetMessageId?: number };
  UserInfo: { userId: number };
  GroupInfo: { groupId: number };
};

export type AuthStackParamList = {
  Login: undefined;
  Register: undefined;
};

import type { NavigatorScreenParams } from '@react-navigation/native';

export type MainTabParamList = {
  Chat: NavigatorScreenParams<ChatStackParamList>;
  Friend: NavigatorScreenParams<FriendStackParamList>;
  Group: NavigatorScreenParams<GroupStackParamList>;
  Mine: NavigatorScreenParams<MineStackParamList>;
};

export type ChatStackParamList = {
  ChatList: undefined;
  ChatBox: { chatId: string; type: 'PRIVATE' | 'GROUP' | 'SYSTEM'; targetId: number; targetMessageId?: number };
export type FriendStackParamList = {
  FriendList: undefined;
  FriendRequestList: undefined;
  UserSearch: undefined;
export type GroupStackParamList = {
  GroupList: undefined;
  GroupDetail: {
    groupId: number;
export type MineStackParamList = {
  MineHome: undefined;
  PersonalProfile: undefined;
  MyQrCode: undefined;
  Settings: undefined;
  AccountSecurity: undefined;
  ComplaintHistory: undefined;
  ComplaintInitiate: { type: number; id: number; name: string };
  ChangePassword: undefined;
  About: undefined;
  BindPhone: undefined;
  BindEmail: undefined;
  RealName: undefined;
  TeenagerMode: undefined;
  PrivacySettings: undefined;
  Unregister: undefined;
};
