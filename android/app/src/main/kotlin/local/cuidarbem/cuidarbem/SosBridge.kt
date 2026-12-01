package local.cuidarbem.cuidarbem

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.Build
import android.view.accessibility.AccessibilityManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Sem chamada de teste ou modo que simule sucesso de telefonia. */
class SosBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel=MethodChannel(messenger,"local.cuidarbem/sos")
    private val audio=activity.getSystemService(Activity.AUDIO_SERVICE) as AudioManager
    private val accessibility=activity.getSystemService(Activity.ACCESSIBILITY_SERVICE) as AccessibilityManager
    private val handler=Handler(Looper.getMainLooper())
    private var permission: MethodChannel.Result?=null
    private var signalResult: MethodChannel.Result?=null
    private var tone: ToneGenerator?=null
    private var focus: AudioFocusRequest?=null
    private val finish=Runnable { finishSignal(true) }
    private val audioListener=AudioManager.OnAudioFocusChangeListener { state -> if(state<0) finishSignal(false) }
    private fun valid(number: String?)=number!=null && Regex("^\\+?[0-9]{8,15}$").matches(number)
    init {
        channel.setMethodCallHandler { call,result ->
            when(call.method) {
                "capabilities" -> result.success(mapOf("canDial" to (Intent(Intent.ACTION_DIAL,Uri.parse("tel:")).resolveActivity(activity.packageManager)!=null),"directPermission" to (activity.checkSelfPermission(Manifest.permission.CALL_PHONE)==PackageManager.PERMISSION_GRANTED),"screenReader" to accessibility.isTouchExplorationEnabled))
                "validateNumber" -> result.success(valid(call.argument<String>("number")))
                "requestDirectPermission" -> {
                    if(permission!=null) result.error("busy","Solicitacao em andamento.",null)
                    else if(activity.checkSelfPermission(Manifest.permission.CALL_PHONE)==PackageManager.PERMISSION_GRANTED) result.success(true)
                    else { permission=result; activity.requestPermissions(arrayOf(Manifest.permission.CALL_PHONE),7108) }
                }
                "signal" -> startSignal(result)
                "stopSignal" -> { finishSignal(false); result.success(null) }
                "call" -> {
                    val number=call.argument<String>("number")
                    val direct=call.argument<Boolean>("direct")?:false
                    if(!valid(number)) result.error("invalid_number","Telefone invalido.",null)
                    else if(audio.mode!=AudioManager.MODE_NORMAL) result.error("busy","Telefonia ocupada.",null)
                    else if(direct && activity.checkSelfPermission(Manifest.permission.CALL_PHONE)!=PackageManager.PERMISSION_GRANTED) result.error("permission_denied","Use o discador ou configure a permissao.",null)
                    else {
                        finishSignal(false)
                        try {
                            activity.startActivity(Intent(if(direct) Intent.ACTION_CALL else Intent.ACTION_DIAL,Uri.fromParts("tel",number!!,null)))
                            result.success(if(direct) "direct_requested" else "dialer_opened")
                        } catch(_:ActivityNotFoundException) { result.error("unavailable","Telefonia indisponivel.",null) }
                        catch(_:SecurityException) { result.error("permission_denied","Permissao indisponivel.",null) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
    @Suppress("DEPRECATION")
    private fun startSignal(result: MethodChannel.Result) {
        finishSignal(false)
        if(accessibility.isTouchExplorationEnabled || audio.mode!=AudioManager.MODE_NORMAL) { result.success(false); return }
        try {
            signalResult=result
            val granted=if(Build.VERSION.SDK_INT>=26) {
                focus=AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION).build())
                    .setOnAudioFocusChangeListener(audioListener).build()
                audio.requestAudioFocus(focus!!)
            } else { audio.requestAudioFocus(audioListener,AudioManager.STREAM_MUSIC,AudioManager.AUDIOFOCUS_GAIN_TRANSIENT) }
            if(granted!=AudioManager.AUDIOFOCUS_REQUEST_GRANTED) { finishSignal(false); return }
            tone=ToneGenerator(AudioManager.STREAM_MUSIC,70)
            if(tone?.startTone(ToneGenerator.TONE_PROP_BEEP,350)!=true) { finishSignal(false); return }
            handler.postDelayed(finish,350)
        } catch(_:Exception) { finishSignal(false) }
    }
    @Suppress("DEPRECATION")
    private fun finishSignal(success: Boolean) {
        handler.removeCallbacks(finish)
        val result=signalResult; signalResult=null
        tone?.stopTone();tone?.release();tone=null
        if(Build.VERSION.SDK_INT>=26) focus?.let { audio.abandonAudioFocusRequest(it) }
        else if(result!=null) audio.abandonAudioFocus(audioListener)
        focus=null
        result?.success(success)
    }
    fun onPermissions(requestCode: Int,grantResults: IntArray) {
        if(requestCode!=7108) return
        val result=permission; permission=null
        result?.success(grantResults.firstOrNull()==PackageManager.PERMISSION_GRANTED)
    }
    fun close() {
        finishSignal(false)
        permission?.error("activity_closed","Solicitacao interrompida.",null);permission=null
        channel.setMethodCallHandler(null)
    }
}
