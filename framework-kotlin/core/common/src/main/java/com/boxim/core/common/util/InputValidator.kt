package com.boxim.core.common.util

import com.boxim.core.common.constants.InputConstraints

object InputValidator {
    private val userNameRegex: Regex by lazy {
        Regex("^[a-zA-Z0-9_]{${InputConstraints.USER_NAME_MIN},${InputConstraints.USER_NAME_MAX}}$")
    }

    fun clamp(value: String, maxLength: Int): String = value.take(maxLength)

    fun trimmedLength(value: String): Int = value.trim().length

    fun isWithinTrimmedRange(value: String, minLength: Int, maxLength: Int): Boolean {
        val length = trimmedLength(value)
        return length in minLength..maxLength
    }

    fun isWithinTrimmedMax(value: String, maxLength: Int): Boolean {
        return trimmedLength(value) <= maxLength
    }

    fun isValidUserName(value: String): Boolean {
        return userNameRegex.matches(value.trim())
    }

    fun isValidDefaultUserName(value: String): Boolean {
        return isWithinTrimmedRange(
            value = value,
            minLength = InputConstraints.USER_NAME_MIN,
            maxLength = InputConstraints.USER_NAME_MAX
        ) && isValidUserName(value)
    }
}
