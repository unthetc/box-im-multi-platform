package com.boxim.core.media.picker

import android.net.Uri
import com.luck.picture.lib.config.PictureMimeType
import com.luck.picture.lib.entity.LocalMedia
import java.io.File

fun LocalMedia.toPickUri(): Uri? {
    val path = availablePath ?: path ?: return null
    return if (PictureMimeType.isContent(path)) Uri.parse(path) else Uri.fromFile(File(path))
}
