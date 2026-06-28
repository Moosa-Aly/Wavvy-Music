package com.wavvy.music

import android.graphics.Color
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

    // Apply immersive mode immediately so nav bar is hidden from the start.
    // Status bar stays visible, nav bar hidden (swipe to reveal, auto-hides after 2-3s).
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyCustomImmersiveMode()
    }

    private fun applyCustomImmersiveMode() {
        WindowCompat.setDecorFitsSystemWindows(window, false)

        // Force navigation bar to be fully transparent — no dark scrim
        window.navigationBarColor = Color.TRANSPARENT
        window.statusBarColor = Color.TRANSPARENT

        // Disable the contrast-enforced dark scrim on Android 10+ (API 29+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
            window.isStatusBarContrastEnforced = false
        }

        val controller = WindowInsetsControllerCompat(window, window.decorView)

        // Show both status and navigation bars (they will be transparent)
        controller.show(WindowInsetsCompat.Type.systemBars())

        // Light icons on dark background
        controller.isAppearanceLightNavigationBars = false
        controller.isAppearanceLightStatusBars = false
    }
}
