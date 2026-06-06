package com.boxim.feature.chat.domain.parser

import android.content.Context
import com.boxim.core.ui.R
import org.json.JSONArray
import org.json.JSONObject

object I18nKeyedMessageFormatter {

    fun format(raw: String, currentUserId: Long?, context: Context): String {
        val trimmed = raw.trim()
        if (!trimmed.startsWith("{")) {
            return SystemTipSanitizer.sanitize(raw)
        }
        return try {
            val obj = JSONObject(trimmed)
            val key = obj.optString("key", "")
            if (key.isEmpty()) {
                return SystemTipSanitizer.sanitize(raw)
            }
            val resId = keyToResId(key) ?: return SystemTipSanitizer.sanitize(raw)
            val params = obj.optJSONArray("params")
            val args = paramsToArgStrings(params)
            val formatted = if (args.isEmpty()) {
                context.getString(resId)
            } else {
                context.getString(resId, *args.toTypedArray())
            }
            applyUserPlaceholders(formatted, currentUserId, context)
        } catch (_: Exception) {
            SystemTipSanitizer.sanitize(raw)
        }
    }

    private fun paramsToArgStrings(params: JSONArray?): List<String> {
        if (params == null || params.length() == 0) return emptyList()
        return (0 until params.length()).map { i ->
            if (params.isNull(i)) {
                ""
            } else {
                when (val v = params.opt(i)) {
                    null, JSONObject.NULL -> ""
                    is String -> v
                    is Number -> v.toString()
                    else -> v.toString()
                }
            }
        }
    }

    private fun applyUserPlaceholders(text: String, currentUserId: Long?, context: Context): String {
        var result = text
        val uid = currentUserId
        if (uid != null && uid != 0L) {
            val selfPattern = Regex("#\\{([^:#]+):$uid\\}")
            val you = context.getString(R.string.i18n_parse_tip_you)
            result = selfPattern.replace(result) { you }
        }
        return SystemTipSanitizer.sanitize(result)
    }

    private fun keyToResId(key: String): Int? = when (key) {
        "tip.group.disband" -> R.string.i18n_tip_group_disband
        "tip.group.quit" -> R.string.i18n_tip_group_quit
        "tip.group.remove" -> R.string.i18n_tip_group_remove
        "tip.group.invite" -> R.string.i18n_tip_group_invite
        "tip.group.joinByCard" -> R.string.i18n_tip_group_join_by_card
        "tip.group.joinByQr" -> R.string.i18n_tip_group_join_by_qr
        "tip.group.topMessage" -> R.string.i18n_tip_group_top_message
        "tip.group.mutedAll" -> R.string.i18n_tip_group_muted_all
        "tip.group.unmutedAll" -> R.string.i18n_tip_group_unmuted_all
        "tip.group.memberMuted" -> R.string.i18n_tip_group_member_muted
        "tip.group.memberUnmuted" -> R.string.i18n_tip_group_member_unmuted
        "tip.group.addManager" -> R.string.i18n_tip_group_add_manager
        "tip.group.removeManager" -> R.string.i18n_tip_group_remove_manager
        "tip.group.rtcStart" -> R.string.i18n_tip_group_rtc_start
        "tip.group.rtcEnd" -> R.string.i18n_tip_group_rtc_end
        "tip.group.banned" -> R.string.i18n_tip_group_banned
        "tip.group.unbanned" -> R.string.i18n_tip_group_unbanned
        "tip.group.userBanned" -> R.string.i18n_tip_group_user_banned
        "tip.friend.becameFriend" -> R.string.i18n_tip_friend_became_friend
        "tip.friend.relationRemoved" -> R.string.i18n_tip_friend_relation_removed
        "tip.recall.quote" -> R.string.i18n_tip_recall_quote
        "tip.recall.self" -> R.string.i18n_tip_recall_self
        "tip.recall.byOther" -> R.string.i18n_tip_recall_by_other
        "tip.recall.privateSelf" -> R.string.i18n_tip_recall_private_self
        "tip.recall.privateOther" -> R.string.i18n_tip_recall_private_other
        "merge.title.chatHistory" -> R.string.i18n_merge_title_chat_history
        "merge.title.groupChatHistory" -> R.string.i18n_merge_title_group_chat_history
        "merge.title.privateChatHistory" -> R.string.i18n_merge_title_private_chat_history
        "act.rtc.notConnected" -> R.string.i18n_act_rtc_not_connected
        "act.rtc.rejected" -> R.string.i18n_act_rtc_rejected
        "act.rtc.cancelled" -> R.string.i18n_act_rtc_cancelled
        "act.rtc.duration" -> R.string.i18n_act_rtc_duration
        else -> null
    }
}
