package com.wavvy.music.metadata

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MetadataChannelHandler : MethodChannel.MethodCallHandler {

    private val handler = MetadataHandler()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ping" -> result.success(true)

            "readId3Tags" -> {
                Thread {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val tags = handler.readTags(filePath)
                    mainHandler.post { result.success(tags) }
                }.start()
            }

            "readCoverArt" -> {
                Thread {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val art = handler.readCoverArt(filePath)
                    mainHandler.post { result.success(art) }
                }.start()
            }

            "writeId3Tags" -> {
                Thread {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val tags = call.argument<Map<String, String>>("tags") ?: emptyMap()
                    val success = handler.writeTags(filePath, tags)
                    mainHandler.post { result.success(success) }
                }.start()
            }

            "writeCoverArt" -> {
                Thread {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val coverFilePath = call.argument<String>("coverFilePath") ?: ""
                    val success = handler.writeCoverArt(filePath, coverFilePath)
                    mainHandler.post { result.success(success) }
                }.start()
            }

            else -> result.notImplemented()
        }
    }
}
