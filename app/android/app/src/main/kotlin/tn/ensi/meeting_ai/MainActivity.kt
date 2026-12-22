package tn.ensi.meeting_ai

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Chapter 4 - receiving an implicit Intent.
 *
 * The manifest declares an intent-filter ACTION_SEND + text/plain, so MeetingAI
 * appears in the system "Share" sheet of other apps (WhatsApp, Notes, Gmail...).
 * Here we read the text with getStringExtra(Intent.EXTRA_TEXT) and give it to
 * the Flutter side through a MethodChannel.
 */
class MainActivity : FlutterActivity() {

    private var sharedText: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        readIntent(intent)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "meetingai/intent")
            .setMethodCallHandler { call, result ->
                if (call.method == "getSharedText") {
                    result.success(sharedText)
                    sharedText = null // consumed: do not open it twice
                } else {
                    result.notImplemented()
                }
            }
    }

    // launchMode="singleTop": a new share while the app is open arrives here
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        readIntent(intent)
    }

    private fun readIntent(i: Intent?) {
        if (i?.action == Intent.ACTION_SEND && i.type?.startsWith("text/") == true) {
            sharedText = i.getStringExtra(Intent.EXTRA_TEXT)
        }
    }
}
