package com.boxim.core.common.util

import android.content.Context
import android.widget.Toast

object AppStoreExperienceHelper {
    const val MESSAGE = "此功能在完整版客户端中提供，请前往应用市场下载体验"

    fun show(context: Context) {
        Toast.makeText(context, MESSAGE, Toast.LENGTH_LONG).show()
    }
}
