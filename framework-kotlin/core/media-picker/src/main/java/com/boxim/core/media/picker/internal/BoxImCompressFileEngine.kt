package com.boxim.core.media.picker.internal

import android.content.Context
import android.net.Uri
import com.luck.picture.lib.config.PictureMimeType
import com.luck.picture.lib.engine.CompressFileEngine
import com.luck.picture.lib.interfaces.OnKeyValueResultCallbackListener
import com.luck.picture.lib.utils.DateUtils
import top.zibin.luban.CompressionPredicate
import top.zibin.luban.Luban
import top.zibin.luban.OnNewCompressListener
import top.zibin.luban.OnRenameListener
import java.io.File

internal class BoxImCompressFileEngine : CompressFileEngine {

    override fun onStartCompress(
        context: Context?,
        source: ArrayList<Uri?>?,
        call: OnKeyValueResultCallbackListener?,
    ) {
        if (context == null || source == null || call == null) return
        val list = source.filterNotNull()
        if (list.isEmpty()) return
        Luban.with(context)
            .load(list)
            .ignoreBy(100)
            .setRenameListener(object : OnRenameListener {
                override fun rename(filePath: String): String {
                    val indexOf = filePath.lastIndexOf(".")
                    val postfix = if (indexOf != -1) filePath.substring(indexOf) else ".jpg"
                    return DateUtils.getCreateFileName("CMP_") + postfix
                }
            })
            .filter(object : CompressionPredicate {
                override fun apply(path: String): Boolean {
                    if (PictureMimeType.isUrlHasImage(path) && !PictureMimeType.isHasHttp(path)) {
                        return true
                    }
                    return !PictureMimeType.isUrlHasGif(path)
                }
            })
            .setCompressListener(object : OnNewCompressListener {
                override fun onStart() {}

                override fun onSuccess(sourcePath: String, compressFile: File) {
                    call.onCallback(sourcePath, compressFile.absolutePath)
                }

                override fun onError(sourcePath: String, e: Throwable) {
                    call.onCallback(sourcePath, null)
                }
            })
            .launch()
    }
}
