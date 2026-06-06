package com.boxim.core.common.push

import android.content.Context
import dagger.hilt.android.qualifiers.ApplicationContext
import javax.inject.Inject
import javax.inject.Singleton

class PendingPushCidStore @Inject constructor(
    @ApplicationContext context: Context
) {
    private val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun savePending(cid: String) {
        prefs.edit().putString(KEY_PENDING, cid).apply()
    }

    fun peekPending(): String? = prefs.getString(KEY_PENDING, null)

    fun clearPending() {
        prefs.edit().remove(KEY_PENDING).apply()
    }

    companion object {
        private const val PREFS = "boxim_getui_cid"
        private const val KEY_PENDING = "pending_cid"
    }
}
