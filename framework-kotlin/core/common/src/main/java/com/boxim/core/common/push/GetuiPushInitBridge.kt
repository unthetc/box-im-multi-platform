package com.boxim.core.common.push

object GetuiPushInitBridge {
    private var initBlock: (() -> Unit)? = null

    fun register(block: () -> Unit) {
        initBlock = block
    }

    fun runAfterPrivacyAccepted() {
        initBlock?.invoke()
    }
}
