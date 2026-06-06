package com.boxim.core.common.constants

object InputConstraints {
    const val USER_NAME_MIN = 4
    const val USER_NAME_MAX = 10

    const val NICK_NAME_MIN = 1
    const val NICK_NAME_MAX = 10
    const val SIGNATURE_MAX = 64
    const val FRIEND_REMARK_MAX = 32

const val FRIEND_APPLY_REMARK_MAX = 100
    const val COMPLAINT_CONTENT_MAX = 200

    const val GROUP_NAME_MIN = 1
    const val GROUP_NAME_MAX = 18
    const val GROUP_REMARK_MAX = 18
    const val GROUP_NICK_NAME_MAX = 18
    const val GROUP_NOTICE_MAX = 200

const val PHONE_NUMBER_MAX = 11
const val SMS_VERIFY_CODE_MAX = 6
const val EMAIL_INPUT_MAX = 30
const val LOGIN_ACCOUNT_INPUT_MAX = EMAIL_INPUT_MAX

const val IMAGE_CAPTCHA_CODE_MAX = 8
const val REAL_NAME_MAX = 50
const val ID_CARD_NUMBER_MAX = 18
}
