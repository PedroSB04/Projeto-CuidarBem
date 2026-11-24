package local.cuidarbem.cuidarbem_platform_probe

import android.Manifest
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private var pendingCall: MethodChannel.Result? = null
    private var pendingNumber: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "local.cuidarbem/platform_probe")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "moveToBackground" -> {
                        val debug = applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE != 0
                        if (debug) result.success(moveTaskToBack(true))
                        else result.error("debug_only", "Operação restrita ao diagnóstico debug.", null)
                    }
                    "capabilities" -> {
                        val manager = getSystemService(NotificationManager::class.java)
                        result.success(mapOf(
                            "timeZone" to TimeZone.getDefault().id,
                            "fullScreen" to (Build.VERSION.SDK_INT < 34 || manager.canUseFullScreenIntent())
                        ))
                    }
                    "requestCall" -> {
                        val number = call.argument<String>("number")
                        val direct = call.argument<Boolean>("direct") ?: false
                        if (number == null || !Regex("^\\+?[0-9]{8,15}$").matches(number)) {
                            result.error("invalid_number", "Informe um número de teste válido.", null)
                        } else if (pendingCall != null) {
                            result.error("busy", "Já há uma solicitação de permissão.", null)
                        } else if (direct && checkSelfPermission(Manifest.permission.CALL_PHONE) != PackageManager.PERMISSION_GRANTED) {
                            pendingCall = result
                            pendingNumber = number
                            requestPermissions(arrayOf(Manifest.permission.CALL_PHONE), 7101)
                        } else {
                            launchPhone(number, direct, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun launchPhone(number: String, direct: Boolean, result: MethodChannel.Result) {
        try {
            val intent = Intent(if (direct) Intent.ACTION_CALL else Intent.ACTION_DIAL, Uri.fromParts("tel", number, null))
            startActivity(intent)
            // Significa apenas que o sistema aceitou abrir a solicitação.
            result.success(true)
        } catch (_: ActivityNotFoundException) {
            result.error("unavailable", "Não há aplicativo de telefonia disponível.", null)
        } catch (_: SecurityException) {
            result.error("permission_denied", "A permissão de chamada não foi concedida.", null)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 7101) return
        val result = pendingCall ?: return
        val number = pendingNumber
        pendingCall = null
        pendingNumber = null
        if (number != null && grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            launchPhone(number, true, result)
        } else {
            result.error("permission_denied", "Permissão negada. Use a opção de abrir discador.", null)
        }
    }

    override fun onDestroy() {
        pendingCall?.error("activity_closed", "Solicitação interrompida pelo sistema.", null)
        pendingCall = null
        pendingNumber = null
        super.onDestroy()
    }
}
