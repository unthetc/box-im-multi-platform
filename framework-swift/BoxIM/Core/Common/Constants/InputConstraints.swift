import Foundation

enum InputConstraints {
    static let userNameMin = 4
    static let userNameMax = 10

    static let passwordMin = 6
    static let passwordMax = 18

    static let nickNameMin = 1
    static let nickNameMax = 10
    static let signatureMax = 64
    static let friendRemarkMax = 32

    static let friendApplyRemarkMax = 100

    static let complaintContentMax = 200

    static let groupNameMin = 1
    static let groupNameMax = 18
    static let groupRemarkMax = 18
    static let groupNickNameMax = 18
    static let groupNoticeMax = 200

    static let phoneNumberMax = 11
    static let smsVerifyCodeMax = 6
    static let emailInputMax = 30

    /// 登录账号输入上限
    static let loginAccountInputMax = emailInputMax

    static let imageCaptchaCodeMax = 8

    static let realNameMax = 50
    static let idCardNumberMax = 18
}
