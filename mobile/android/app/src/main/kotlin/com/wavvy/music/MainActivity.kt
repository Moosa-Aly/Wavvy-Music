package com.wavvy.music

import android.os.Build
import android.os.Bundle
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.wavvy.music.metadata.MetadataChannelHandler

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.wavvy.music/systemui"
    private val METADATA_CHANNEL = "com.wavvy.music/metadata"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "setBottomNavHiddenSticky") {
                applyCustomImmersiveMode()
                result.success(true)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METADATA_CHANNEL)
            .setMethodCallHandler(MetadataChannelHandler())
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyCustomImmersiveMode()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            applyCustomImmersiveMode()
        }
    }

    private fun applyCustomImmersiveMode() {
        WindowCompat.setDecorFitsSystemWindows(window, false)

        val controller = WindowInsetsControllerCompat(window, window.decorView)

        // Swipe se nav bar temporarily appear, phir 1-2 sec mein auto-hide
        controller.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE

        // Status bar permanently visible
        controller.show(WindowInsetsCompat.Type.statusBars())

        // Navigation bar hidden (swipe to reveal, auto-hide)
        controller.hide(WindowInsetsCompat.Type.navigationBars())
    }
}
