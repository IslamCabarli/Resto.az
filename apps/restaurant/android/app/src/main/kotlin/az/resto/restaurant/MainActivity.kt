package az.resto.restaurant

import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "az.resto.restaurant/alerts")
            .setMethodCallHandler { call, result ->
                if (call.method != "newOrder") {
                    result.notImplemented()
                } else {
                    try {
                        val tone = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 80)
                        Handler(Looper.getMainLooper()).postDelayed({ tone.release() }, 650)
                        result.success(tone.startTone(ToneGenerator.TONE_PROP_ACK, 400))
                    } catch (_: RuntimeException) {
                        result.success(false)
                    }
                }
            }
    }
}
