package local.cuidarbem.cuidarbem

import android.app.Activity
import android.app.KeyguardManager
import android.os.Bundle
import android.os.Build
import android.content.Intent
import android.view.Gravity
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Button

/** A atividade visível no bloqueio contém apenas texto genérico. */
class AlarmGateActivity : Activity() {
    private val keyguard get() = getSystemService(KEYGUARD_SERVICE) as KeyguardManager
    override fun onNewIntent(next: Intent) { super.onNewIntent(next); intent = next; if (!keyguard.isKeyguardLocked) openApp() }
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        if (!keyguard.isKeyguardLocked) { openApp(); return }
        if (Build.VERSION.SDK_INT >= 27) { setShowWhenLocked(true); setTurnScreenOn(true) }
        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER
            setPadding(32, 32, 32, 32); setBackgroundColor(0xfff0faf8.toInt())
        }
        layout.addView(TextView(this).apply { text = "CuidarBem\nVocê tem um lembrete. Desbloqueie para consultar."; textSize = 24f; setTextColor(0xff003e36.toInt()) })
        layout.addView(Button(this).apply {
            text = "DESBLOQUEAR E ABRIR"; textSize = 22f
            minHeight = (72 * resources.displayMetrics.density).toInt()
            setOnClickListener {
                if (Build.VERSION.SDK_INT >= 26) keyguard.requestDismissKeyguard(this@AlarmGateActivity, object : KeyguardManager.KeyguardDismissCallback() {
                    override fun onDismissSucceeded() { openApp() }
                })
            }
        })
        setContentView(layout)
    }
    private fun openApp() {
        if (keyguard.isKeyguardLocked) return
        startActivity(Intent(this, MainActivity::class.java).apply {
            action = intent.action
            intent.extras?.let { putExtras(it) }
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        })
        finish()
    }
}
