package com.wavvy.music.metadata

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MetadataChannelHandler : MethodChannel.MethodCallHandler {

    private val handler = MetadataHandler()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ping" -> result.success(true)

            "readId3Tags" -> {
                val filePath = call.argument<String>("filePath") ?: ""
                val tags = handler.readTags(filePath)
                result.success(tags)
            }

            "writeId3Tags" -> {
                val filePath = call.argument<String>("filePath") ?: ""
                val tags = call.argument<Map<String, String>>("tags") ?: emptyMap()
                val success = handler.writeTags(filePath, tags)
                result.success(success)
            }

            else -> result.notImplemented()
        }
    }
}
