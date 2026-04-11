
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { SettingCell } from '../../core/ui/component/SettingCell';
import { findUserApi, deleteFriendApi, setFriendTopApi, setFriendDndApi, type SearchUserResponse } from '../../feature/friend/data/api/FriendApi';
import { chatRepository } from '../../feature/chat/data/repository/ChatRepositoryImpl';
import { GlobalStateManager } from '../../core/common/state/GlobalStateManager';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';
import { AvatarImage } from '../../core/ui/component/AvatarImage';
import { SettingSwitchCell } from '../../core/ui/component/SettingSwitchCell';
import { Routes } from '../../core/navigation/Routes';
import { addToBlacklistApi, removeFromBlacklistApi } from '../../feature/friend/data/api/BlacklistApi';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Entry
@Component
struct UserInfoPage {
  @State displayUserId: string = '';
  @State loading: boolean = true;
  @State user: SearchUserResponse | null = null;
  @State isTop: boolean = false;
  @State isDnd: boolean = false;
  @State isBlocked: boolean = false;
  private resManager: IResourceManager | null = null;

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) this.resManager = ctxObj.resourceManager;
    }
    const p = this.getUIContext().getRouter().getParams() as Record<string, string | number> | undefined;
    if (p == null) {
      return;
    }
    const raw = p['userId'];
    if (typeof raw === 'number') {
      this.displayUserId = String(raw);
    } else if (typeof raw === 'string') {
      this.displayUserId = raw;
    }
    void this.load();
  }

  private getStr(resId: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(resId.id) : '';
  }

  onPageShow(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    const uid = parseInt(this.displayUserId, 10) || 0;
    if (uid <= 0) {
      this.user = null;
      this.loading = false;
      return;
    }
    try {
      const res = await findUserApi(uid);
      if (isApiSuccess(res) && res.data) {
        this.user = res.data;
        this.isBlocked = res.data.isInBlacklist === true;
        
        try {
          const chat = await chatRepository.getChat(this.chatId());
          this.isTop = chat != null ? chat.isTop : false;
          this.isDnd = chat != null ? chat.isDnd : false;
        } catch {
          this.isTop = false;
          this.isDnd = false;
        }
      } else {
        this.user = null;
      }
    } catch {
      this.user = null;
    }
    this.loading = false;
  }

  private chatId(): string {
    const uid = parseInt(this.displayUserId, 10) || 0;
    return uid > 0 ? `private_${uid}` : '';
  }

  private displayTitle(): Resource {
    return $r('app.string.user_info_title');
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: this.displayTitle(),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(24);
      } else if (this.user != null) {
        Scroll() {
          Column({ space: BoxImDimens.Spacing.md }) {
            
            Column() {
              Row({ space: BoxImDimens.Spacing.md }) {
                AvatarImage({
                  url: this.user!.headImage ?? null,
                  name: this.user!.nickName ?? (this.user!.userName ?? ''),
                  avatarSize: BoxImDimens.Avatar.xl
                });
                Column() {
                  Text(this.user!.nickName ?? (this.user!.userName ?? ''))
                    .fontSize(BoxImDimens.TextSize.md)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis });
                  Text(this.user!.userName ?? '')
                    .fontSize(BoxImDimens.TextSize.sm)
                    .fontColor($r('app.color.text_secondary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ top: 2 });
                  Text($r('app.string.user_set_remark'))
                    .fontSize(BoxImDimens.TextSize.sm)
                    .fontColor($r('app.color.tab_selected'))
                    .margin({ top: 6 })
                    .onClick(() => {
                      const uid = parseInt(this.displayUserId, 10) || 0;
                      this.getUIContext().getRouter().pushUrl({ url: Routes.FRIEND_REMARK, params: { friendId: uid } });
                    });
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start);
              }
              .width('100%')
              .padding(BoxImDimens.Spacing.lg);
            }
            .width('100%')
            .backgroundColor($r('app.color.background_white'))
            .borderRadius(BoxImDimens.Radius.lg);

            
            Column() {
              SettingSwitchCell({
                titleRes: $r('app.string.mute_chat'),
                checked: this.isDnd,
                insetDivider: true,
                topRadius: BoxImDimens.Radius.lg,
                onCheckedChange: (checked: boolean) => {
                  this.isDnd = checked;
                  const cid = this.chatId();
                  if (cid.length > 0) {
                    
                    void chatRepository.setChatDnd(cid, checked);
                  } else {
                    const uid = parseInt(this.displayUserId, 10) || 0;
                    void setFriendDndApi(uid, checked);
                    GlobalStateManager.notifyRefreshChats();
                  }
                }
              });
              SettingSwitchCell({
                titleRes: $r('app.string.pin_chat'),
                checked: this.isTop,
                insetDivider: true,
                onCheckedChange: (checked: boolean) => {
                  this.isTop = checked;
                  const cid = this.chatId();
                  if (cid.length > 0) {
                    void chatRepository.setChatTop(cid, checked);
                  } else {
                    const uid = parseInt(this.displayUserId, 10) || 0;
                    void setFriendTopApi(uid, checked);
                    GlobalStateManager.notifyRefreshChats();
                  }
                }
              });
              SettingSwitchCell({
                titleRes: $r('app.string.join_blacklist'),
                checked: this.isBlocked,
                insetDivider: true,
                bottomRadius: BoxImDimens.Radius.lg,
                onCheckedChange: async (checked: boolean) => {
                  const uid = parseInt(this.displayUserId, 10) || 0;
                  if (uid <= 0) return;
                  
                  if (checked) {
                    try {
                      const name = (this.user?.nickName ?? this.user?.userName ?? '').trim();
                      const msg = this.getStr($r('app.string.add_blacklist_confirm')).replace('%s', name.length > 0 ? name : String(uid));
                      const r = await this.getUIContext().getPromptAction().showDialog({
                        title: $r('app.string.add_blacklist_title'),
                        message: msg,
                        buttons: [
                          { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
                          { text: $r('app.string.confirm'), color: $r('app.color.error') }
                        ]
                      });
                      if (r.index !== 1) {
                        this.isBlocked = false;
                        return;
                      }
                      const res = await addToBlacklistApi(uid);
                      if (isApiSuccess(res)) {
                        this.isBlocked = true;
                      } else {
                        this.isBlocked = false;
                      }
                    } catch {
                      this.isBlocked = false;
                    }
                  } else {
                    try {
                      const res = await removeFromBlacklistApi(uid);
                      if (isApiSuccess(res)) {
                        this.isBlocked = false;
                      } else {
                        this.isBlocked = true;
                      }
                    } catch {
                      this.isBlocked = true;
                    }
                  }
                }
              });
            }
            .width('100%');

            
            Column() {
              SettingCell({
                titleRes: $r('app.string.find_chat_history'),
                insetDivider: true,
                topRadius: BoxImDimens.Radius.lg,
                onPressed: () => {
                  const cid = this.chatId();
                  if (cid.length === 0) return;
                  this.getUIContext().getRouter().pushUrl({
                    url: Routes.CHAT_HISTORY,
                    params: { chatId: cid, backStepsToMain: '2' }
                  });
                }
              });
              SettingCell({
                titleRes: $r('app.string.clear_chat_history'),
                insetDivider: true,
                onPressed: async () => {
                  const cid = this.chatId();
                  if (cid.length === 0) return;
                  try {
                    const r = await this.getUIContext().getPromptAction().showDialog({
                      title: $r('app.string.clear_chat_history'),
                      message: $r('app.string.clear_chat_history_confirm'),
                      buttons: [
                        { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
                        { text: $r('app.string.confirm'), color: $r('app.color.error') }
                      ]
                    });
                    if (r.index !== 1) return;
                    
                    await chatRepository.deleteAllMessages(cid);
                    GlobalStateManager.notifyChatUpdated(cid);
                    GlobalStateManager.notifyRefreshChats();
                  } catch {
                  }
                }
              });
              SettingCell({
                titleRes: $r('app.string.complaint'),
                insetDivider: true,
                bottomRadius: BoxImDimens.Radius.lg,
                onPressed: () => {
                  const uid = parseInt(this.displayUserId, 10) || 0;
                  if (uid <= 0) return;
                  const name = (this.user?.nickName ?? this.user?.userName ?? '').trim();
                  this.getUIContext().getRouter().pushUrl({
                    url: Routes.COMPLAINT_INITIATE,
                    params: {
                      type: 1,
                      id: String(uid),
                      name: encodeURIComponent(name.length > 0 ? name : String(uid))
                    }
                  });
                }
              });
            }
            .width('100%');

            
            Row({ space: BoxImDimens.Spacing.md }) {
              Button($r('app.string.voice_call'))
                .layoutWeight(1)
                .height(48)
                .fontColor($r('app.color.badge_text'))
                .backgroundColor($r('app.color.tab_selected'))
                .borderRadius(BoxImDimens.Radius.md)
                .onClick(() => {
                  const uid = parseInt(this.displayUserId, 10) || 0;
                  if (uid <= 0) return;
                  try {
                    this.getUIContext().getRouter().pushUrl({
                      url: Routes.PRIVATE_CALL,
                      params: {
                        userId: uid,
                        userName: (this.user!.nickName ?? this.user!.userName ?? ''),
                        avatar: (this.user!.headImage ?? ''),
                        mode: 'voice'
                      }
                    });
                  } catch {
                  }
                });
              Button($r('app.string.video_call'))
                .layoutWeight(1)
                .height(48)
                .fontColor($r('app.color.badge_text'))
                .backgroundColor($r('app.color.tab_selected'))
                .borderRadius(BoxImDimens.Radius.md)
                .onClick(() => {
                  const uid = parseInt(this.displayUserId, 10) || 0;
                  if (uid <= 0) return;
                  try {
                    this.getUIContext().getRouter().pushUrl({
                      url: Routes.PRIVATE_CALL,
                      params: {
                        userId: uid,
                        userName: (this.user!.nickName ?? this.user!.userName ?? ''),
                        avatar: (this.user!.headImage ?? ''),
                        mode: 'video'
                      }
                    });
                  } catch {
                  }
                });
            }
            .width('100%');

            Button($r('app.string.send_message'))
              .height(BoxImDimens.Button.heightLg)
              .width('100%')
              .fontColor($r('app.color.badge_text'))
              .backgroundColor($r('app.color.tab_selected'))
              .borderRadius(BoxImDimens.Radius.md)
              .onClick(() => {
                const cid = this.chatId();
                if (cid.length === 0) return;
                GlobalStateManager.emitOpenChatRequest({ chatId: cid, messageId: 0 });
                this.getUIContext().getRouter().back();
              });

            Button($r('app.string.delete_friend'))
              .height(BoxImDimens.Button.heightLg)
              .width('100%')
              .fontColor($r('app.color.error'))
              .backgroundColor($r('app.color.background_white'))
              .borderRadius(BoxImDimens.Radius.md)
              .onClick(async () => {
                try {
                  const uid = parseInt(this.displayUserId, 10) || 0;
                  if (uid <= 0) return;
                  const name = (this.user?.nickName ?? this.user?.userName ?? '').trim();
                  const msg = this.getStr($r('app.string.friend_delete_confirm_content')).replace('%s', name.length > 0 ? name : String(uid));
                  const r = await this.getUIContext().getPromptAction().showDialog({
                    title: $r('app.string.friend_delete_confirm_title'),
                    message: msg,
                    buttons: [
                      { text: $r('app.string.cancel'), color: $r('app.color.text_secondary') },
                      { text: $r('app.string.confirm'), color: $r('app.color.error') }
                    ]
                  });
                  if (r.index !== 1) return;
                  await deleteFriendApi(uid);
                  if (this.user != null) {
                    
                    this.user.isFriend = false;
                  }
                  GlobalStateManager.notifyRefreshFriends();
                  GlobalStateManager.notifyRefreshChats();
                  this.getUIContext().getRouter().back();
                } catch {
                }
              });
          }
          .width('100%')
          .padding({
            left: BoxImDimens.Spacing.lg,
            right: BoxImDimens.Spacing.lg,
            top: BoxImDimens.Spacing.sm,
            bottom: BoxImDimens.Spacing.xl
          });
        }
        .width('100%')
        .layoutWeight(1)
        .align(Alignment.TopStart);
      } else {
        Text($r('app.string.placeholder_page_hint'))
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .padding(24);
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'));
  }
}
