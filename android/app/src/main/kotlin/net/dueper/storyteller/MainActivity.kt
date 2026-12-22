package net.dueper.storyteller

import android.app.ActivityManager
import android.content.Context
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity serve a just_audio_background per l'audio in background.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Canale "storyteller/kiosk": blocco schermo sull'app (screen pinning).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "storyteller/kiosk")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isLocked" -> result.success(isLocked())
                    "lock" -> result.success(runCatching { startLockTask() }.isSuccess)
                    "unlock" -> result.success(runCatching { stopLockTask() }.isSuccess)
                    "keepAwake" -> {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(true)
                    }
                    "letSleep" -> {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isLocked(): Boolean {
        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        return am.lockTaskModeState != ActivityManager.LOCK_TASK_MODE_NONE
    }
}
