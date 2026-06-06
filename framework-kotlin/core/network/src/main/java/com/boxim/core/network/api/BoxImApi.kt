// 请求/响应 DTO 仍在

package com.boxim.core.network.api

import com.boxim.core.network.model.ApiResponse
import com.boxim.core.network.model.UserRequests
import com.boxim.core.network.model.UserResponse
import com.boxim.core.network.model.auth.CaptchaResponse
import com.boxim.core.network.model.auth.LoginRequest
import com.boxim.core.network.model.auth.LoginResponse
import com.boxim.core.network.model.auth.QrLoginRequest
import com.boxim.core.network.model.auth.RefreshTokenResponse
import com.boxim.core.network.model.auth.RegisterRequest
import com.boxim.core.network.model.auth.ResetPasswordRequest
import com.boxim.core.network.model.auth.SendEmailCodeRequest
import com.boxim.core.network.model.auth.SendSmsCodeRequest
import com.boxim.core.network.model.auth.UserInfoResponse
import com.boxim.core.network.model.chat.MessageRequest
import com.boxim.core.network.model.chat.OfflineMessageResponse
import com.boxim.core.network.model.chat.SendMessageResponse
import com.boxim.core.network.model.chat.SystemMessageContentResponse
import com.boxim.core.network.model.friend.ForwardMessageRequest
import com.boxim.core.network.model.friend.FriendDndRequest
import com.boxim.core.network.model.friend.FriendRequestResponse
import com.boxim.core.network.model.friend.FriendResponse
import com.boxim.core.network.model.friend.FriendTopRequest
import com.boxim.core.network.model.friend.SearchUserResponse
import com.boxim.core.network.model.friend.SendFriendRequest
import com.boxim.core.network.model.friend.UpdateFriendRequest
import com.boxim.core.network.model.group.AllowInviteRequest
import com.boxim.core.network.model.group.AllowShareCardRequest
import com.boxim.core.network.model.group.CreateGroupRequest
import com.boxim.core.network.model.group.GroupDndRequest
import com.boxim.core.network.model.group.GroupMemberResponse
import com.boxim.core.network.model.group.GroupResponse
import com.boxim.core.network.model.group.GroupTopRequest
import com.boxim.core.network.model.group.JoinGroupRequest
import com.boxim.core.network.model.group.InviteMembersRequest
import com.boxim.core.network.model.common.BizTokenDto
import com.boxim.core.network.model.group.GroupJoinByTokenRequest
import com.boxim.core.network.model.group.ManagerRequest
import com.boxim.core.network.model.group.MuteAllRequest
import com.boxim.core.network.model.group.MuteMembersRequest
import com.boxim.core.network.model.group.RemoveMembersRequest
import com.boxim.core.network.model.group.UpdateGroupRequest
import com.boxim.core.network.model.complaint.ComplaintDetailResponse
import com.boxim.core.network.model.complaint.ComplaintPageItem
import com.boxim.core.network.model.complaint.ComplaintRequest
import com.boxim.core.network.model.file.FileUploadResponse
import com.boxim.core.network.model.file.VideoUploadResponse
import com.boxim.core.network.model.realname.RealNameAuthInfoResponse
import com.boxim.core.network.model.realname.RealNameAuthRequest
import com.boxim.core.network.model.sticker.StickerAlbumResponse
import com.boxim.core.network.model.sticker.CustomStickerAddRequest
import com.boxim.core.network.model.sticker.CustomStickerResponse
import com.boxim.core.network.model.sticker.StickerResponse
import com.boxim.core.network.model.system.SystemConfigResponse
import okhttp3.RequestBody
import retrofit2.http.Body
import retrofit2.http.DELETE
import retrofit2.http.GET
import retrofit2.http.HTTP
import retrofit2.http.Header
import retrofit2.http.Multipart
import retrofit2.http.POST
import retrofit2.http.PUT
import retrofit2.http.Part
import retrofit2.http.Path
import retrofit2.http.Query


interface AuthApi {
    @POST("login")
    suspend fun login(@Body request: LoginRequest): ApiResponse<LoginResponse>
    @POST("register")
    suspend fun register(@Body request: RegisterRequest): ApiResponse<Any?>
    @PUT("refreshToken")
    suspend fun refreshToken(@Header("refreshToken") refreshToken: String): ApiResponse<RefreshTokenResponse>
    @GET("user/self")
    suspend fun getUserInfo(): ApiResponse<UserInfoResponse>
    @GET("captcha/create")
    suspend fun getCaptcha(): ApiResponse<CaptchaResponse>
    // 图形验证码
    @POST("captcha/img/code")
    suspend fun getImageCaptcha(): ApiResponse<CaptchaResponse>
    @GET("captcha/img/vertify")
    suspend fun verifyImageCaptcha(
        @Query("id") id: String,
        @Query("code") code: String
    ): ApiResponse<Boolean>
    @POST("captcha/sms/code")
    suspend fun sendSmsCode(@Body request: SendSmsCodeRequest): ApiResponse<Any?>
    @POST("captcha/mail/code")
    suspend fun sendEmailCode(@Body request: SendEmailCodeRequest): ApiResponse<Any?>
    @PUT("resetPwd")
    suspend fun resetPassword(@Body request: ResetPasswordRequest): ApiResponse<Any?>
    @POST("qrLogin/confirm")
    suspend fun confirmQrLogin(@Body request: QrLoginRequest): ApiResponse<Any?>
    @HTTP(method = "DELETE", path = "qrLogin/cancel", hasBody = true)
    suspend fun cancelQrLogin(@Body request: QrLoginRequest): ApiResponse<Any?>
}


interface UserApi {
    @GET("user/self")
    suspend fun getSelfInfo(): ApiResponse<UserResponse>
    @PUT("user/update")
    suspend fun updateUser(@Body request: UserRequests.UpdateUserRequest): ApiResponse<Any?>
    @PUT("modifyPwd")
    suspend fun modifyPassword(@Body request: UserRequests.ChangePasswordRequest): ApiResponse<Any?>
    @PUT("user/bindPhone")
    suspend fun bindPhone(@Body request: UserRequests.BindPhoneRequest): ApiResponse<Any?>
    @PUT("user/bindEmail")
    suspend fun bindEmail(@Body request: UserRequests.BindEmailRequest): ApiResponse<Any?>
    @PUT("user/manualApprove")
    suspend fun setManualApprove(@Query("enabled") enabled: Boolean): ApiResponse<Any?>
    @PUT("user/audioTip")
    suspend fun setAudioTip(@Query("enabled") enabled: Boolean): ApiResponse<Any?>
    @POST("user/reportCid")
    suspend fun reportCid(@Query("cid") cid: String): ApiResponse<Any?>
    @DELETE("user/removeCid")
    suspend fun removeCid(): ApiResponse<Any?>
    @DELETE("unregister")
    suspend fun unregister(): ApiResponse<Any?>
}


interface FileApi {
    @Multipart
    @POST("image/upload")
    suspend fun uploadImage(
        @Part file: okhttp3.MultipartBody.Part,
        @Query("isPermanent") isPermanent: Boolean = false,
        @Query("thumbSize") thumbSize: Int = 50
    ): ApiResponse<FileUploadResponse>
    @Multipart
    @POST("file/upload")
    suspend fun uploadFile(@Part file: okhttp3.MultipartBody.Part): ApiResponse<String>
    @Multipart
    @POST("video/upload")
    suspend fun uploadVideo(@Part file: okhttp3.MultipartBody.Part): ApiResponse<VideoUploadResponse>
    @Multipart
    @POST("file/upload")
    suspend fun uploadVoice(@Part file: okhttp3.MultipartBody.Part): ApiResponse<String>
}


interface SystemApi {
    @GET("system/config")
    suspend fun getConfig(): ApiResponse<SystemConfigResponse>
}


interface StickerApi {
    @GET("sticker/albums")
    suspend fun getAlbums(): ApiResponse<List<StickerAlbumResponse>>
    @GET("sticker/stickers/{albumId}")
    suspend fun getStickers(@Path("albumId") albumId: Long): ApiResponse<List<StickerResponse>>
    @GET("sticker/stickers/search")
    suspend fun searchStickers(@Query("name") name: String): ApiResponse<List<StickerResponse>>
    @GET("sticker/custom/list")
    suspend fun getCustomStickers(): ApiResponse<List<CustomStickerResponse>>
    @POST("sticker/custom/add")
    suspend fun addCustomSticker(@Body body: CustomStickerAddRequest): ApiResponse<Any?>
    @DELETE("sticker/custom/delete/{id}")
    suspend fun deleteCustomSticker(@Path("id") id: Long): ApiResponse<Any?>
    @PUT("sticker/custom/top/{id}")
    suspend fun topCustomSticker(@Path("id") id: Long): ApiResponse<Any?>
}


interface ComplaintApi {
    @POST("complaint/initiate")
    suspend fun submitComplaint(@Body request: ComplaintRequest): ApiResponse<Any?>
    @GET("complaint/detail")
    suspend fun getComplaintDetail(@Query("id") id: Long): ApiResponse<ComplaintDetailResponse>
    @GET("complaint/page")
    suspend fun getComplaintPage(
        @Query("maxPageId") maxPageId: Long,
        @Query("status") status: Int
    ): ApiResponse<List<ComplaintPageItem>>
}


interface RealNameAuthApi {
    @GET("realname/auth/info")
    suspend fun getAuthInfo(): ApiResponse<RealNameAuthInfoResponse>
    @POST("realname/auth/submit")
    suspend fun submitAuth(@Body request: RealNameAuthRequest): ApiResponse<Any?>
}


interface FriendApi {
    @GET("friend/list")
    suspend fun getFriendList(): ApiResponse<List<FriendResponse>>
    @GET("friend/find/{friendId}")
    suspend fun getFriendInfo(@Path("friendId") friendId: Long): ApiResponse<FriendResponse>
    @GET("user/search")
    suspend fun searchUsers(@Query("name") keyword: String): ApiResponse<List<SearchUserResponse>>
    @POST("friend/request/apply")
    suspend fun sendFriendRequest(@Body request: SendFriendRequest): ApiResponse<FriendRequestResponse>
    @GET("friend/request/list")
    suspend fun getFriendRequestList(): ApiResponse<List<FriendRequestResponse>>
    @POST("friend/request/approve")
    suspend fun approveFriendRequest(@Query("id") requestId: Long): ApiResponse<Any?>
    @POST("friend/request/reject")
    suspend fun rejectFriendRequest(@Query("id") requestId: Long): ApiResponse<Any?>
    @POST("friend/request/recall")
    suspend fun recallFriendRequest(@Query("id") requestId: Long): ApiResponse<Any?>
    @PUT("friend/update/remark")
    suspend fun updateFriend(@Body request: UpdateFriendRequest): ApiResponse<Any?>
    @DELETE("friend/delete/{friendId}")
    suspend fun deleteFriend(@Path("friendId") friendId: Long): ApiResponse<Any?>
    @GET("user/find/{userId}")
    suspend fun findUser(@Path("userId") userId: Long): ApiResponse<SearchUserResponse>
    @PUT("friend/dnd")
    suspend fun setDnd(@Body request: FriendDndRequest): ApiResponse<Any?>
    @PUT("friend/top")
    suspend fun setTop(@Body request: FriendTopRequest): ApiResponse<Any?>
    @POST("blacklist/add")
    suspend fun addToBlacklist(@Query("userId") userId: Long): ApiResponse<Any?>
    @DELETE("blacklist/remove")
    suspend fun removeFromBlacklist(@Query("userId") userId: Long): ApiResponse<Any?>
    @POST("message/private/send")
    suspend fun forwardPrivateMessage(@Body request: ForwardMessageRequest): ApiResponse<Any?>
}


interface GroupApi {
    @GET("group/list")
    suspend fun getGroupList(): ApiResponse<List<GroupResponse>>
    @GET("group/find/{groupId}")
    suspend fun getGroupInfo(@Path("groupId") groupId: Long): ApiResponse<GroupResponse>
    @POST("group/create")
    suspend fun createGroup(@Body request: CreateGroupRequest): ApiResponse<GroupResponse>
    @PUT("group/modify")
    suspend fun updateGroup(@Body request: UpdateGroupRequest): ApiResponse<GroupResponse>
    @DELETE("group/delete/{groupId}")
    suspend fun dismissGroup(@Path("groupId") groupId: Long): ApiResponse<Any?>
    @DELETE("group/quit/{groupId}")
    suspend fun quitGroup(@Path("groupId") groupId: Long): ApiResponse<Any?>
    @GET("group/members/{groupId}")
    suspend fun getGroupMembers(@Path("groupId") groupId: Long): ApiResponse<List<GroupMemberResponse>>
    @POST("group/invite")
    suspend fun inviteMembers(@Body request: InviteMembersRequest): ApiResponse<Any?>
    @HTTP(method = "DELETE", path = "group/members/remove", hasBody = true)
    suspend fun removeMembers(@Body request: RemoveMembersRequest): ApiResponse<Any?>
    @PUT("group/setManager")
    suspend fun setManager(
        @Query("groupId") groupId: Long,
        @Query("userId") userId: Long,
        @Query("isManager") isManager: Boolean
    ): ApiResponse<Any?>
    @PUT("group/members/muted")
    suspend fun muteMembers(@Body request: MuteMembersRequest): ApiResponse<Any?>
    @PUT("group/muted")
    suspend fun muteAll(@Body request: MuteAllRequest): ApiResponse<Any?>
    @PUT("group/allowInvite")
    suspend fun setAllowInvite(@Body request: AllowInviteRequest): ApiResponse<Any?>
    @PUT("group/allowShareCard")
    suspend fun setAllowShareCard(@Body request: AllowShareCardRequest): ApiResponse<Any?>
    @GET("group/qrcode/token/{groupId}")
    suspend fun generateGroupQrcodeToken(@Path("groupId") groupId: Long): ApiResponse<BizTokenDto>

    @GET("group/card/token/{groupId}")
    suspend fun generateGroupCardToken(@Path("groupId") groupId: Long): ApiResponse<BizTokenDto>

    @POST("group/join")
    suspend fun joinGroup(@Body request: JoinGroupRequest): ApiResponse<GroupResponse>

    @POST("group/join")
    suspend fun joinGroup(@Body request: GroupJoinByTokenRequest): ApiResponse<GroupResponse>
    @POST("group/setTopMessage/{groupId}")
    suspend fun setTopMessage(
        @Path("groupId") groupId: Long,
        @Query("messageId") messageId: Long
    ): ApiResponse<Any?>
    @DELETE("group/removeTopMessage/{groupId}")
    suspend fun removeTopMessage(@Path("groupId") groupId: Long): ApiResponse<Any?>
    @DELETE("group/hideTopMessage/{groupId}")
    suspend fun hideTopMessage(@Path("groupId") groupId: Long): ApiResponse<Any?>
    @PUT("group/top")
    suspend fun setTop(@Body request: GroupTopRequest): ApiResponse<Any?>
    @PUT("group/dnd")
    suspend fun setDnd(@Body request: GroupDndRequest): ApiResponse<Any?>
    @POST("group/manager/add")
    suspend fun addManagers(@Body request: ManagerRequest): ApiResponse<Any?>
    @HTTP(method = "DELETE", path = "group/manager/remove", hasBody = true)
    suspend fun removeManagers(@Body request: ManagerRequest): ApiResponse<Any?>
}


interface ChatApi {
    @GET("message/private/loadOfflineMessage")
    suspend fun loadPrivateOfflineMessages(@Query("minId") minId: Long = 0): ApiResponse<List<OfflineMessageResponse>>
    @GET("message/group/loadOfflineMessage")
    suspend fun loadGroupOfflineMessages(@Query("minId") minId: Long = 0): ApiResponse<List<OfflineMessageResponse>>
    @PUT("message/private/readed")
    suspend fun markPrivateAsRead(@Query("friendId") friendId: Long): ApiResponse<Any?>
    @PUT("message/group/readed")
    suspend fun markGroupAsRead(@Query("groupId") groupId: Long): ApiResponse<Any?>
}


interface MessageApi {
    @POST("message/private/send")
    suspend fun sendPrivateMessage(@Body request: MessageRequest): ApiResponse<SendMessageResponse>
    @POST("message/group/send")
    suspend fun sendGroupMessage(@Body request: MessageRequest): ApiResponse<SendMessageResponse>
    @DELETE("message/private/recall/{messageId}")
    suspend fun recallPrivateMessage(@Path("messageId") messageId: Long): ApiResponse<Any?>
    @DELETE("message/group/recall/{messageId}")
    suspend fun recallGroupMessage(@Path("messageId") messageId: Long): ApiResponse<Any?>
    @GET("message/private/maxReadedId")
    suspend fun getMaxReadedId(@Query("friendId") friendId: Long): ApiResponse<Long>
    @GET("message/group/findReadedUsers")
    suspend fun findReadedUsers(
        @Query("groupId") groupId: Long,
        @Query("messageId") messageId: Long
    ): ApiResponse<List<Long>>
    @GET("message/system/content")
    suspend fun getSystemMessageContent(@Query("id") messageId: Long): ApiResponse<SystemMessageContentResponse>
    @PUT("message/system/readed")
    suspend fun markSystemMessageReaded(@Query("maxSeqNo") maxSeqNo: Long): ApiResponse<Any?>
}
