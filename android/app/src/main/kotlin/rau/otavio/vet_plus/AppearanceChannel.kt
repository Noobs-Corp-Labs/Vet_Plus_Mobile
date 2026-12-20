package rau.otavio.vet_plus

import android.app.Activity
import android.app.UiModeManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Informa ao Android o tema escolhido no app, para a tela de abertura.
 *
 * Contrato: `contracts/appearance.md` da spec 011. Antes do Android 12 não há
 * como informar, e essa tela segue o tema do celular.
 */
class AppearanceChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "rau.otavio.vet_plus/appearance")

    init {
        channel.setMethodCallHandler(::onMethodCall)
    }

    fun dispose() = channel.setMethodCallHandler(null)

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "setNightMode") return result.notImplemented()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            activity.getSystemService(UiModeManager::class.java).setApplicationNightMode(
                when (call.arguments) {
                    "light" -> UiModeManager.MODE_NIGHT_NO
                    "dark" -> UiModeManager.MODE_NIGHT_YES
                    // Neste método, volta a seguir o tema do celular.
                    else -> UiModeManager.MODE_NIGHT_AUTO
                },
            )
        }
        result.success(null)
    }
}
