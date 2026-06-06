// Core/UI/Theme/BoxImStrings.swift

import SwiftUI

/**
 /**
  /**
   /**
    /**
     /**
      * 使用方式
      * Text
      * Text)
      */
enum BoxImStrings {
    
    
    /// 获取本地化字符串
    static func localized(_ key: String) -> String {
        return NSLocalizedString(key, tableName: nil, bundle: AppLanguageManager.currentBundle, value: key, comment: "")
    }
    
    /// 获取带参数的本地化字符串
    static func localized(_ key: String, _ arguments: CVarArg...) -> String {
        let format = NSLocalizedString(key, tableName: nil, bundle: AppLanguageManager.currentBundle, value: key, comment: "")
        return String(format: format, arguments: arguments)
    }
    
    
    enum Common {
        static var appName: String { localized("app_name") }
        static var confirm: String { localized("confirm") }
        static var cancel: String { localized("cancel") }
        static var save: String { localized("save") }
        static var submit: String { localized("submit") }
        static var delete: String { localized("delete") }
        static var edit: String { localized("edit") }
        static var search: String { localized("search") }
        static var clear: String { localized("clear") }
        static var back: String { localized("back") }
        static var more: String { localized("more") }
        static var loading: String { localized("loading") }
        static var retry: String { localized("retry") }
        static var done: String { localized("done") }
        static var close: String { localized("close") }
    }
    
    
    enum Auth {
        static var login: String { localized("login") }
        static var register: String { localized("register") }
        static var logout: String { localized("logout") }
        static var logoutConfirm: String { localized("logout_confirm") }
        static var logoutTip: String { localized("logout_tip") }
        static var username: String { localized("username") }
        static var password: String { localized("password") }
        static var nickname: String { localized("nickname") }
        static var phone: String { localized("phone") }
        static var email: String { localized("email") }
        
        // 登录页面
        static var welcomeLogin: String { localized("auth_welcome_login") }
        static var loginSubtitle: String { localized("auth_login_subtitle") }
        static var usernamePlaceholder: String { localized("auth_username_placeholder") }
        static var passwordPlaceholder: String { localized("auth_password_placeholder") }
        static var agreePrefix: String { localized("auth_agree_prefix") }
        static var userAgreement: String { localized("auth_user_agreement") }
        static var and: String { localized("auth_and") }
        static var privacyPolicy: String { localized("auth_privacy_policy") }
        static var pleaseAgreeProtocol: String { localized("auth_please_agree_protocol") }
        static var loginNow: String { localized("auth_login_now") }
        static var noAccount: String { localized("auth_no_account") }
        static var registerNow: String { localized("auth_register_now") }
        static var forgotPassword: String { localized("auth_forgot_password") }
        static var selectVerifyMethod: String { localized("auth_select_verify_method") }
        static var phoneVerify: String { localized("auth_phone_verify") }
        static var emailVerify: String { localized("auth_email_verify") }
        
        // 注册页面
        static var usernameRegister: String { localized("auth_username_register") }
        static var phoneRegister: String { localized("auth_phone_register") }
        static var emailRegister: String { localized("auth_email_register") }
        static var registerSubtitle: String { localized("auth_register_subtitle") }
        static var phonePlaceholder: String { localized("auth_phone_placeholder") }
        static var emailPlaceholder: String { localized("auth_email_placeholder") }
        static var codePlaceholder: String { localized("auth_code_placeholder") }
        static var setPasswordPlaceholder: String { localized("auth_set_password_placeholder") }
        static var confirmPasswordPlaceholder: String { localized("auth_confirm_password_placeholder") }
        static var getCode: String { localized("auth_get_code") }
        static var registerAndLogin: String { localized("auth_register_and_login") }
        static var hasAccount: String { localized("auth_has_account") }
        static var loginNowSmall: String { localized("auth_login_now_small") }
        static var otherRegisterMethods: String { localized("auth_other_register_methods") }
        static var codeSentToPhone: String { localized("auth_code_sent_to_phone") }
        static var codeSentToEmail: String { localized("auth_code_sent_to_email") }
        
        // 重置密码页面
        static var resetPassword: String { localized("auth_reset_password") }
        static var resetPasswordSubtitle: String { localized("auth_reset_password_subtitle") }
        static var newPasswordPlaceholder: String { localized("auth_new_password_placeholder") }
        static var resetPasswordButton: String { localized("auth_reset_password_button") }
        static var passwordResetSuccess: String { localized("auth_password_reset_success") }
        
        // 错误提示
        static var pleaseInputPhone: String { localized("auth_please_input_phone") }
        static var pleaseInputEmail: String { localized("auth_please_input_email") }
        static var pleaseInputCode: String { localized("auth_please_input_code") }
        static var pleaseInputPassword: String { localized("auth_please_input_password") }
        static var pleaseInputConfirmPassword: String { localized("auth_please_input_confirm_password") }
        static var passwordNotMatch: String { localized("auth_password_not_match") }
        static var phoneFormatError: String { localized("auth_phone_format_error") }
        static var emailFormatError: String { localized("auth_email_format_error") }
        static var pleaseInputUsername: String { localized("auth_please_input_username") }

        static var usernameRuleText: String {
            localized("auth_username_rule", InputConstraints.userNameMin, InputConstraints.userNameMax)
        }

        static var passwordRuleText: String {
            localized("auth_password_rule", InputConstraints.passwordMin, InputConstraints.passwordMax)
        }

        static func loginAccountRuleText() -> String {
            localized("input_rule_max_chars", InputConstraints.loginAccountInputMax)
        }

        static func inputRuleMaxChars(_ max: Int) -> String {
            localized("input_rule_max_chars", max)
        }
    }

    enum FormInput {
        static var groupNameRangeRule: String {
            localized("input_rule_min_max_chars", InputConstraints.groupNameMin, InputConstraints.groupNameMax)
        }

        static var groupNameRangeError: String {
            localized("error_group_name_range", InputConstraints.groupNameMin, InputConstraints.groupNameMax)
        }

        static var groupRemarkMaxError: String {
            localized("error_group_remark_max", InputConstraints.groupRemarkMax)
        }

        static var groupNickInGroupMaxError: String {
            localized("error_group_nickname_max", InputConstraints.groupNickNameMax)
        }

        static var groupNoticeMaxError: String {
            localized("error_group_notice_max", InputConstraints.groupNoticeMax)
        }

        static var profileNicknameRangeError: String {
            localized("error_profile_nickname_range", InputConstraints.nickNameMin, InputConstraints.nickNameMax)
        }

        static var profileSignatureMaxError: String {
            localized("error_profile_signature_max", InputConstraints.signatureMax)
        }

        static var nicknameRuleHint: String {
            localized("auth_nickname_rule", InputConstraints.nickNameMin, InputConstraints.nickNameMax)
        }
    }

    
    enum Tab {
        static var message: String { localized("tab_message") }
        static var friend: String { localized("tab_friend") }
        static var group: String { localized("tab_group") }
        static var mine: String { localized("tab_mine") }
    }
    
    
    enum Message {
        static var title: String { localized("message_list_title") }
        static var emptyTitle: String { localized("message_empty_title") }
        static var emptyContent: String { localized("message_empty_content") }
        static var deleteTitle: String { localized("message_delete_title") }
        static var copy: String { localized("msg_copy") }
        static var recall: String { localized("msg_recall") }
        static var quote: String { localized("msg_quote") }
        static var forward: String { localized("msg_forward") }
        static var recalled: String { localized("msg_recalled") }
        static var copySuccess: String { localized("msg_copy_success") }
        static var unsupported: String { localized("msg_unsupported") }
        static var userCard: String { localized("msg_user_card") }
        static var groupCard: String { localized("msg_group_card") }
        
        static func deleteContent(_ name: String) -> String {
            return localized("message_delete_content", name)
        }
        
        static func readCount(_ count: Int) -> String {
            return localized("chat_read_count", count)
        }
    }
    
    
    enum Menu {
        static var addFriend: String { localized("menu_add_friend") }
        static var createGroup: String { localized("menu_create_group") }
        static var scan: String { localized("menu_scan") }
        static var startChat: String { localized("menu_start_chat") }
        static var deleteChat: String { localized("menu_delete_chat") }
        static var topChat: String { localized("menu_top_chat") }
        static var cancelTop: String { localized("menu_cancel_top") }
        static var dnd: String { localized("menu_dnd") }
        static var cancelDnd: String { localized("menu_cancel_dnd") }
        static var markRead: String { localized("menu_mark_read") }
    }
    
    
    enum Friend {
        static var title: String { localized("friend_list_title") }
        static var emptyTitle: String { localized("friend_empty_title") }
        static var emptyContent: String { localized("friend_empty_content") }
        static var searchHint: String { localized("friend_search_hint") }
        static var newFriend: String { localized("friend_new") }
        static var add: String { localized("friend_add") }
        static var addTitle: String { localized("add_friend_title") }
        static var addSearchHint: String { localized("add_friend_search_hint") }
        static var noResult: String { localized("add_friend_no_result") }
        static var alreadyFriend: String { localized("add_friend_already") }
        static var requestTitle: String { localized("friend_request_title") }
        static var accept: String { localized("friend_request_accept") }
        static var reject: String { localized("friend_request_reject") }
        static var accepted: String { localized("friend_request_accepted") }
        static var rejected: String { localized("friend_request_rejected") }
        static var waiting: String { localized("friend_request_waiting") }
        static var requestEmpty: String { localized("friend_request_empty") }
        static var applyTitle: String { localized("friend_apply_title") }
        static var applyHint: String { localized("friend_apply_message_hint") }
        static var applySent: String { localized("friend_apply_sent") }
        static var applySentTip: String { localized("friend_apply_sent_tip") }
        static var remark: String { localized("friend_remark") }
        static var sendMessage: String { localized("friend_send_message") }
        static var deleteFriend: String { localized("friend_delete") }
        static var blacklist: String { localized("friend_blacklist") }
        
        static func deleteConfirm(_ name: String) -> String {
            return localized("friend_delete_confirm", name)
        }
    }
    
    
    enum Group {
        static var title: String { localized("group_list_title") }
        static var emptyTitle: String { localized("group_empty_title") }
        static var emptyContent: String { localized("group_empty_content") }
        static var searchHint: String { localized("group_search_hint") }
        static var create: String { localized("group_create") }
        static var name: String { localized("group_name") }
        static var nameHint: String { localized("group_name_hint") }
        static var avatar: String { localized("group_avatar") }
        static var remark: String { localized("group_remark") } // 群名备注


        static var myNickname: String { localized("group_my_nickname") } // 我在本群的昵称


        static var notice: String { localized("group_notice") } // 群公告


        static var noticeHint: String { localized("group_notice_hint") } // 请输入群公告


        static var qrcode: String { localized("group_qrcode") }
        static var members: String { localized("group_members") }
        static var dnd: String { localized("group_dnd") }
        static var top: String { localized("group_top") }
        static var clearHistory: String { localized("group_clear_history") }
        static var quit: String { localized("group_quit") }
        static var quitConfirm: String { localized("group_quit_confirm") }
        static var dismiss: String { localized("group_dismiss") }
        static var dismissConfirm: String { localized("group_dismiss_confirm") }
        static var setting: String { localized("group_setting") }
        static var invite: String { localized("group_invite") }
        static var join: String { localized("group_join") }
        static var selectMember: String { localized("group_select_member") }
        
        static func memberCount(_ count: Int) -> String {
            return localized("group_member_count", count)
        }
    }
    
    
    enum Mine {
        static var title: String { localized("mine_title") }
        static var profile: String { localized("mine_profile") }
        static var security: String { localized("mine_security") }
        static var settings: String { localized("mine_settings") }
        static var complaint: String { localized("mine_complaint") } // 我的投诉


        static var favorites: String { localized("mine_favorites") }
        static var qrcode: String { localized("mine_qrcode") }
        static var about: String { localized("mine_about") }
        static var cache: String { localized("mine_cache") }
        
        static func username(_ name: String) -> String {
            return localized("mine_username", name)
        }
    }
    
    
    enum Profile {
        static var editTitle: String { localized("edit_profile_title") }
        static var avatar: String { localized("edit_avatar") }
        static var nickname: String { localized("edit_nickname") }
        static var nicknameHint: String { localized("edit_nickname_hint") }
        static var sex: String { localized("edit_sex") }
        static var male: String { localized("edit_sex_male") }
        static var female: String { localized("edit_sex_female") }
        static var signature: String { localized("edit_signature") }
        static var signatureHint: String { localized("edit_signature_hint") }
        static var success: String { localized("edit_success") }
    }
    
    
    enum Security {
        static var title: String { localized("security_title") }
        static var phone: String { localized("security_phone") }
        static var email: String { localized("security_email") }
        static var password: String { localized("security_password") }
        static var unregister: String { localized("security_unregister") }
        static var unbound: String { localized("security_unbound") }
    }
    
    
    enum Settings {
        static var title: String { localized("settings_title") }
        static var notification: String { localized("settings_notification") }
        static var sound: String { localized("settings_sound") }
        static var vibration: String { localized("settings_vibration") }
        static var preview: String { localized("settings_preview") }
        static var blacklist: String { localized("settings_blacklist") }
        static var language: String { localized("settings_language") }
        static var fontSize: String { localized("settings_font_size") }
    }
    
    
    enum About {
        static var title: String { localized("about_title") }
        static var privacy: String { localized("about_privacy") }
        static var terms: String { localized("about_terms") }
        static var update: String { localized("about_update") }
        
        static func version(_ v: String) -> String {
            return localized("about_version", v)
        }
    }
    
    
    enum QRCode {
        static var myTitle: String { localized("qrcode_my_title") }
        static var scanTip: String { localized("qrcode_scan_tip") }
        static var groupTitle: String { localized("qrcode_group_title") }
        static var groupScanTip: String { localized("qrcode_group_scan_tip") }
    }
    
    
    enum Chat {
        static var inputHint: String { localized("chat_input_hint") }
        static var send: String { localized("chat_send") }
        static var holdToTalk: String { localized("chat_hold_to_talk") }
        static var voice: String { localized("chat_voice") }
        static var image: String { localized("chat_image") }
        static var camera: String { localized("chat_camera") }
        static var file: String { localized("chat_file") }
        static var videoCall: String { localized("chat_video_call") }
        static var audioCall: String { localized("chat_audio_call") }
        static var textExpand: String { localized("chat_text_expand") }
        static var textCollapse: String { localized("chat_text_collapse") }
    }
    
    // - Message Type
    
    enum MsgType {
        static var image: String { localized("msg_type_image") }
        static var voice: String { localized("msg_type_voice") }
        static var video: String { localized("msg_type_video") }
        static var file: String { localized("msg_type_file") }
        static var location: String { localized("msg_type_location") }
        static var sticker: String { localized("msg_type_sticker") }
        static var voiceCall: String { localized("msg_type_voice_call") }
        static var videoCall: String { localized("msg_type_video_call") }
        static var unknown: String { localized("msg_type_unknown") }
    }
    
    
    enum Call {
        static var incomingVoice: String { localized("call_incoming_voice") }
        static var incomingVideo: String { localized("call_incoming_video") }
        static var outgoing: String { localized("call_outgoing") }
        static var connecting: String { localized("call_connecting") }
        static var connected: String { localized("call_connected") }
        static var ended: String { localized("call_ended") }
        static var accept: String { localized("call_accept") }
        static var reject: String { localized("call_reject") }
        static var hangup: String { localized("call_hangup") }
        static var mute: String { localized("call_mute") }
        static var speaker: String { localized("call_speaker") }
    }
    
    
    enum GroupCall {
        static var inviteTitle: String { localized("group_call_invite") }
        static var noAvailable: String { localized("group_call_no_available") }
        static var inCall: String { localized("group_call_in_call") }
        static var inviteText: String { localized("group_call_invite_text") }
        static var otherMembers: String { localized("group_call_other_members") }
        
        static func selected(_ count: Int) -> String {
            return localized("group_call_selected", count)
        }
        
        static func inCallCount(_ count: Int) -> String {
            return "\(count) \(localized("call_connected"))"
        }
    }
    
    
    enum Complaint {
        static var title: String { localized("complaint_title") }
        static var noHistory: String { localized("complaint_no_history") }
        static var progress: String { localized("complaint_progress") }
        static var detail: String { localized("complaint_detail") }
        static var myList: String { localized("complaint_my_list") }
        static var viewHistory: String { localized("complaint_view_history") }
        static var submit: String { localized("complaint_submit") }
        static var submitBtn: String { localized("complaint_submit_btn") }
        static var thanksTip: String { localized("complaint_thanks_tip") }
        static var reviewTip: String { localized("complaint_review_tip") }
        static var uploadFailed: String { localized("complaint_upload_failed") }
        static var targetLabel: String { localized("complaint_type_label") }
        static var reasonLabel: String { localized("complaint_reason_label") }
        static var evidenceLabel: String { localized("complaint_evidence_label") }
        static var contentLabel: String { localized("complaint_content_label") }
        static var processingTip: String { localized("complaint_processing_tip") }
    }
    
    
    enum RealName {
        static var title: String { localized("realname_title") }
        static var nameLabel: String { localized("realname_name_label") }
        static var idCardLabel: String { localized("realname_idcard_label") }
        static var nameHint: String { localized("realname_name_hint") }
        static var idCardHint: String { localized("realname_idcard_hint") }
        static var resubmit: String { localized("realname_resubmit") }
        static var uploadTip: String { localized("realname_upload_tip") }
        static var submitBtn: String { localized("realname_submit") }
        static var clickUpload: String { localized("realname_click_upload") }
    }
    
    // - Image OCR
    
    enum ImageOcr {
        static var title: String { localized("image_ocr_title") }
        static var recognizing: String { localized("image_ocr_recognizing") }
        static var translating: String { localized("image_ocr_translating") }
        static var copyAll: String { localized("image_ocr_copy_all") }
        static var sendToInput: String { localized("image_ocr_send_to_input") }
        static var translateRun: String { localized("image_ocr_translate_run") }
        static var downloadTranslateModels: String { localized("image_ocr_download_translate_models") }
        static var downloadTranslateModelsHint: String { localized("image_ocr_download_translate_models_hint") }
        static var checkingTranslateResources: String { localized("image_ocr_checking_translate_resources") }
        static var downloadingTranslateModels: String { localized("image_ocr_downloading_translate_models") }
        static var noText: String { localized("image_ocr_no_text") }
        static var badgeTranslated: String { localized("image_ocr_badge_translated") }
        
        static func errorMessage(key: String) -> String {
            switch key {
            case "image_ocr_failed": return localized("image_ocr_failed")
            case "image_ocr_no_text": return localized("image_ocr_no_text")
            case "image_ocr_translate_failed": return localized("image_ocr_translate_failed")
            default: return localized("image_ocr_failed")
            }
        }
    }
    
    
    enum TranslateModels {
        static var settingsEntry: String { localized("setting_translate_language_packs") }
        static var screenTitle: String { localized("translate_models_manage_title") }
        static var manageHint: String { localized("translate_model_manage_hint") }
        static var builtin: String { localized("translate_model_builtin") }
        static var statusDownloaded: String { localized("translate_model_status_downloaded") }
        static var statusNotDownloaded: String { localized("translate_model_status_not_downloaded") }
        static func statusDownloadingPercent(_ value: Int) -> String {
            localized("translate_model_status_downloading_percent", value)
        }
        static var download: String { localized("translate_model_download") }
        static var delete: String { localized("translate_model_delete") }
        static var busyDeleting: String { localized("translate_model_busy_deleting") }
        static var deleteConfirmTitle: String { localized("translate_model_delete_confirm_title") }
        static var deleteConfirmMessage: String { localized("translate_model_delete_confirm_message") }
        static var footer: String { localized("translate_model_footer") }
        static var error: String { localized("translate_model_error") }
        static var langEnglish: String { localized("translate_model_lang_english") }
        static var langChinese: String { localized("translate_model_lang_chinese") }
        static var langJapanese: String { localized("translate_model_lang_japanese") }
        static var langKorean: String { localized("translate_model_lang_korean") }
        static var langFrench: String { localized("translate_model_lang_french") }
        static var langGerman: String { localized("translate_model_lang_german") }
        static var langSpanish: String { localized("translate_model_lang_spanish") }
        static var langRussian: String { localized("translate_model_lang_russian") }
        static var langArabic: String { localized("translate_model_lang_arabic") }
        static var langThai: String { localized("translate_model_lang_thai") }
        static var langVietnamese: String { localized("translate_model_lang_vietnamese") }
    }
    
    
    enum ChatHistory {
        static var title: String { localized("chat_history") }
        static var searchHint: String { localized("search_chat_placeholder") }
        static var searchTip: String { localized("search_chat_content") }
        static var files: String { localized("tool_file") }
        static var imageVideo: String { localized("chat_history_image") }
        static var noResult: String { localized("search_no_result") }
        static var locate: String { localized("msg_menu_locate_quote") }
    }
    
    
    enum Emoji {
        static var searchHint: String { localized("emoji_search_hint") }
        static var noResult: String { localized("emoji_no_result") }
        static var loading: String { localized("emoji_loading") }
        static var searchEmpty: String { localized("emoji_search_empty_hint") }
    }
    
    
    enum File {
        static var previewTitle: String { localized("file_preview_title") }
        static var downloadFailed: String { localized("file_download_failed") }
        static var downloading: String { localized("loading") }
        static var download: String { localized("msg_menu_download") }
    }
    
    
    enum GroupInfo {
        static var infoTitle: String { localized("group_info_title") }
        static var notice: String { localized("group_notice") }
        static var share: String { localized("group_share") }
        static var manager: String { localized("group_manager") }
        static var settings: String { localized("group_settings") }
        static var complaint: String { localized("group_complaint") }
        static var owner: String { localized("group_owner") }
        static var viewAll: String { localized("group_view_all") }
        static var addManager: String { localized("group_add_manager") }
        static var noAvailableMembers: String { localized("group_no_available_members") }
        static var muted: String { localized("group_muted") }
        static var remove: String { localized("group_remove") }
        static var noMembers: String { localized("group_no_members") }
        static var addMembers: String { localized("group_add_members") }
        static var selectFriendTip: String { localized("group_select_friend_tip") }
        static var clearConfirm: String { localized("group_clear_confirm") }
        
        static func managerCount(_ count: Int) -> String {
            return localized("group_manager_count", count)
        }
        
        static func removeManagerConfirm(_ name: String) -> String {
            return localized("group_remove_manager_confirm", name)
        }
        
        static func inviteCount(_ count: Int) -> String {
            return localized("group_invite_count", count)
        }
    }
    
    
    enum System {
        static var noNotification: String { localized("system_no_notification") }
        static var viewDetail: String { localized("system_view_detail") }
    }
    
    
    enum Scan {
        static var title: String { localized("scan_title") }
        static var hint: String { localized("scan_hint") }
    }
    
    
    enum Alert {
        static var error: String { localized("unknown_error") }
        static var recallTitle: String { localized("msg_recall_title") }
        static var recallConfirm: String { localized("msg_recall_confirm") }
        static var topTitle: String { localized("msg_menu_top") }
        static var loginExpired: String { localized("qr_login_title") }
        static var relogin: String { localized("login") }
        static var saveSuccess: String { localized("qrcode_saved") }
        static var saveFailed: String { localized("file_download_failed") }
        static var applySent: String { localized("friend_apply_sent") }
        static var scanResult: String { localized("scan_title") }
    }
    
    
    enum Teenager {
        static var title: String { localized("teenager_title") }
        static var enabledTitle: String { localized("teenager_enabled_title") }
        static var enabledTip: String { localized("teenager_enabled_tip") }
        static var close: String { localized("teenager_close") }
        static var open: String { localized("teenager_open") }
        static var closeConfirm: String { localized("teenager_close_confirm") }
        
        static func intro(_ appName: String) -> String {
            return localized("teenager_intro", appName)
        }
    }
}
