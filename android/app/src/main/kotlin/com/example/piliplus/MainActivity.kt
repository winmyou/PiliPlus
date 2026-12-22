package com.example.piliplus

import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.view.WindowManager.LayoutParams
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        if (AndroidHelper.isFoldable) {
            AndroidHelper.ToDart.onConfigurationChanged?.run()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.piliplus/overlay_config",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "ensure" -> {
                    val name = call.argument<String>("name")
                    val dir = call.argument<String>("relativeDir") ?: "PiliPlus"
                    val def = call.argument<String>("default") ?: ""
                    if (name == null) {
                        result.error("bad_arg", "name required", null)
                    } else {
                        result.success(ConfigStore.ensure(this, name, dir, def))
                    }
                }

                "read" -> {
                    val name = call.argument<String>("name")
                    val dir = call.argument<String>("relativeDir") ?: "PiliPlus"
                    if (name == null) {
                        result.error("bad_arg", "name required", null)
                    } else {
                        result.success(ConfigStore.read(this, name, dir))
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        AndroidHelper.ToDart.onUserLeaveHint?.run()
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration?) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        AndroidHelper.isPipMode = isInPictureInPictureMode
    }
}
