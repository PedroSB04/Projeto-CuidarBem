package local.cuidarbem.cuidarbem

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.media.AudioManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var focus: AudioFocusRequest? = null
    private var sos: SosBridge? = null
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        sos = SosBridge(this,engine.dartExecutor.binaryMessenger)
        val bridge = MethodChannel(engine.dartExecutor.binaryMessenger, "local.cuidarbem/audio_guard")
        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
        bridge.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkPortugueseVoice" -> {
                    var probe: TextToSpeech? = null
                    probe = TextToSpeech(this) { status ->
                        Handler(Looper.getMainLooper()).post {
                            try {
                                val tts = probe
                                val requested = Locale.forLanguageTag("pt-BR")
                                val support = if (status == TextToSpeech.SUCCESS) tts?.isLanguageAvailable(requested) ?: -1 else -1
                                val selected = if (support >= TextToSpeech.LANG_COUNTRY_AVAILABLE) tts?.setLanguage(requested) ?: -1 else -1
                                val voice = tts?.voice
                                val ready = selected >= TextToSpeech.LANG_COUNTRY_AVAILABLE && voice != null && voice.locale.language.lowercase(Locale.ROOT) in setOf("pt", "por") && !voice.isNetworkConnectionRequired && !voice.features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED)
                                result.success(mapOf("ready" to ready, "support" to support, "name" to voice?.name, "locale" to voice?.locale?.toLanguageTag()))
                            } catch (_: Exception) { result.success(mapOf("ready" to false)) }
                            finally { probe?.shutdown() }
                        }
                    }
                }
                "fullScreenAllowed" -> result.success(Build.VERSION.SDK_INT < 34 || (getSystemService(NOTIFICATION_SERVICE) as android.app.NotificationManager).canUseFullScreenIntent())
                "begin" -> {
                    if (audio.mode != AudioManager.MODE_NORMAL || (getSystemService(ACCESSIBILITY_SERVICE) as android.view.accessibility.AccessibilityManager).isTouchExplorationEnabled) { result.success(false) }
                    else {
                        val listener = AudioManager.OnAudioFocusChangeListener { state ->
                            if (state == AudioManager.AUDIOFOCUS_LOSS || state == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT || state == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK) bridge.invokeMethod("interrupted", null)
                        }
                        if (Build.VERSION.SDK_INT >= 26) {
                            focus?.let { audio.abandonAudioFocusRequest(it) }
                            focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                                .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                                .setOnAudioFocusChangeListener(listener).build()
                            result.success(audio.requestAudioFocus(focus!!) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED)
                        } else { result.success(false) }
                    }
                }
                "end" -> { if (Build.VERSION.SDK_INT >= 26) focus?.let { audio.abandonAudioFocusRequest(it) }; focus = null; result.success(null) }
                else -> result.notImplemented()
            }
        }
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode,permissions,grantResults)
        sos?.onPermissions(requestCode,grantResults)
    }
    override fun onDestroy() {
        sos?.close();sos=null
        focus?.let { (getSystemService(AUDIO_SERVICE) as AudioManager).abandonAudioFocusRequest(it) };focus=null
        super.onDestroy()
    }
}
