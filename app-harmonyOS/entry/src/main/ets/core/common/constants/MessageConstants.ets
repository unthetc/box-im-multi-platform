


import { displayLabelFromContent } from '../util/LocationMessageUtils';
import { transformEmojiCodes } from '../util/EmojiUtils';

export enum MessageType {
  
  TEXT = 0,              
  IMAGE = 1,             
  FILE = 2,              
  AUDIO = 3,             
  VIDEO = 4,             
  USER_CARD = 5,         
  GROUP_CARD = 6,        
  STICKER = 7,           
  MERGE_FORWARD = 8,     
  LOCATION = 9,          

  
  RECALL = 10,           
  READED = 11,           
  RECEIPT = 12,          

  
  TIP_TIME = 20,         
  TIP_TEXT = 21,         

  
  LOADING = 30,          

  
  ACT_RT_VOICE = 40,     
  ACT_RT_VIDEO = 41,     

  
  USER_BANNED = 50,      
  SYSTEM_MESSAGE = 53,   
  USER_UNREG = 54,       

  
  FRIEND_REQ_APPLY = 70,     
  FRIEND_REQ_APPROVE = 71,   
  FRIEND_REQ_REJECT = 72,    
  FRIEND_REQ_RECALL = 73,    
  FRIEND_NEW = 80,           
  FRIEND_DEL = 81,           
  FRIEND_ONLINE = 82,        
  FRIEND_DND = 83,           
  FRIEND_TOP = 84,           

  
  GROUP_NEW = 90,            
  GROUP_DEL = 91,            
  GROUP_TOP_MESSAGE = 92,    
  GROUP_DND = 93,            
  GROUP_TOP = 94,            
  GROUP_ALL_MUTED = 95,      
  GROUP_MEMBER_MUTED = 96,   

  
  RTC_SETUP_VOICE = 100,     
  RTC_SETUP_VIDEO = 101,     
  RTC_ACCEPT = 102,          
  RTC_REJECT = 103,          
  RTC_CANCEL = 104,          
  RTC_FAILED = 105,          
  RTC_HANDUP = 106,          
  RTC_OFFER = 107,           
  RTC_ANSWER = 108,          
  RTC_CANDIDATE = 109,       

  
  RTC_GROUP_SETUP = 200,     
  RTC_GROUP_ACCEPT = 201,    
  RTC_GROUP_REJECT = 202,    
  RTC_GROUP_FAILED = 203,    
  RTC_GROUP_CANCEL = 204,    
  RTC_GROUP_QUIT = 205,      
  RTC_GROUP_INVITE = 206,    
  RTC_GROUP_JOIN = 207,      
  RTC_GROUP_OFFER = 208,     
  RTC_GROUP_ANSWER = 209,    
  RTC_GROUP_CANDIDATE = 210, 
  RTC_GROUP_DEVICE = 211,    
  RTC_GROUP_INFO = 212       
}


export const VOICE_MESSAGE_TYPE: number = MessageType.AUDIO;

export enum MessageStatus {
  FAILED = -2,       
  SENDING = -1,      
  PENDING = 0,       
  DELIVERED = 1,     
  RECALL = 2,        
  READED = 3         
}

export enum UserState {
  OFFLINE = 0,       
  FREE = 1,          
  BUSY = 2           
}

export enum TerminalType {
  WEB = 0,           
  APP = 1            
}

export enum RequestStatus {
  PENDING = 1,       
  APPROVED = 2,      
  REJECTED = 3,      
  EXPIRED = 4        
}




export function getContentPreview(type: number, content: string): string {
  if (type === MessageType.TEXT || type === MessageType.TIP_TIME || type === MessageType.TIP_TEXT || type === MessageType.SYSTEM_MESSAGE) {
    const raw = content && content.length > 0 ? content : '';
    
    return transformEmojiCodes(raw);
  }
  if (type === MessageType.MERGE_FORWARD) {
    return getMessageTypeDesc(MessageType.MERGE_FORWARD);
  }
  if (type === MessageType.LOCATION) {
    const label = displayLabelFromContent(content ?? '');
    if (label.length > 0) {
      return label;
    }
    return getMessageTypeDesc(MessageType.LOCATION);
  }
  return getMessageTypeDesc(type as MessageType) || '[消息]';
}

export function getMessageTypeDesc(type: MessageType): string {
  switch (type) {
    case MessageType.TEXT:
      return '';              
    case MessageType.IMAGE:
      return '[图片]';
    case MessageType.FILE:
      return '[文件]';
    case MessageType.AUDIO:
      return '[语音]';
    case MessageType.VIDEO:
      return '[视频]';
    case MessageType.USER_CARD:
      return '[个人名片]';
    case MessageType.GROUP_CARD:
      return '[群名片]';
    case MessageType.STICKER:
      return '[动画表情]';
    case MessageType.MERGE_FORWARD:
      return '[合并转发]';
    case MessageType.LOCATION:
      return '[位置]';
    case MessageType.RECALL:
      return '[消息已撤回]';
    case MessageType.ACT_RT_VOICE:
      return '[语音通话]';
    case MessageType.ACT_RT_VIDEO:
      return '[视频通话]';
    case MessageType.SYSTEM_MESSAGE:
      return '[系统消息]';
    default:
      return '[消息]';
  }
}

export function isNormalMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 0 && value < 10;
}

export function isTipMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 20 && value < 30;
}

export function isActionMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 40 && value < 50;
}

export function isRtcPrivateMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 100 && value < 200;
}

export function isRtcGroupMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 200 && value < 300;
}

export function isRtcMessage(type: MessageType): boolean {
  return isRtcPrivateMessage(type) || isRtcGroupMessage(type);
}

export function isSystemMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 50 && value <= 59;
}

export function isFriendMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 70 && value <= 89;
}

export function isGroupMessage(type: MessageType): boolean {
  const value: number = type as number;
  return value >= 90 && value <= 99;
}

