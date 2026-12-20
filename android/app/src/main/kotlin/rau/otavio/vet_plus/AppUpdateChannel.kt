package rau.otavio.vet_plus

import android.app.Activity
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

/**
 * Instala a versão nova do próprio app.
 *
 * Contrato: `contracts/app-interfaces.md` da spec 010. Quem confere se o
 * arquivo é o publicado é o Dart; o Android exige a mesma assinatura.
 */
class AppUpdateChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "rau.otavio.vet_plus/app_update")
    private val folder = File(activity.cacheDir, "app_update")
    private val packageInstaller = activity.packageManager.packageInstaller
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    private var permissionResult: MethodChannel.Result? = null
    private var installResult: MethodChannel.Result? = null

    private val statusAction = "${activity.packageName}.APP_UPDATE_STATUS"
    private val statusReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = onStatus(intent)
    }

    init {
        worker.execute(::cleanUp)
        ContextCompat.registerReceiver(
            activity,
            statusReceiver,
            IntentFilter(statusAction),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        channel.setMethodCallHandler(::onMethodCall)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        activity.unregisterReceiver(statusReceiver)
        worker.shutdown()
    }

    fun onActivityResult(requestCode: Int): Boolean {
        when (requestCode) {
            PERMISSION_REQUEST -> {
                permissionResult?.success(canInstall())
                permissionResult = null
            }
            // Fechar a confirmação sem responder nem sempre gera um aviso.
            CONFIRM_REQUEST -> main.postDelayed({ fail("cancelled") }, CONFIRM_RESULT_DELAY_MS)
            else -> return false
        }
        return true
    }

    /** Apaga as sobras de um download ou de uma instalação que não terminou. */
    private fun cleanUp() {
        folder.deleteRecursively()
        try {
            packageInstaller.mySessions.forEach { packageInstaller.abandonSession(it.sessionId) }
        } catch (error: RuntimeException) {
            Log.w(TAG, "Sessão já encerrada", error)
        }
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // No mesmo executor da limpeza, para só responder depois dela.
            "folder" -> worker.execute { main.post { result.success(folder.path) } }
            "androidSdk" -> result.success(Build.VERSION.SDK_INT)
            "canInstall" -> result.success(canInstall())
            "requestPermission" -> requestPermission(result)
            "install" -> install(File(call.argument<String>("path")!!), result)
            else -> result.notImplemented()
        }
    }

    /** Antes do Android 8, a autorização é do aparelho, e o sistema a pede ao instalar. */
    private fun canInstall(): Boolean =
        Build.VERSION.SDK_INT < 26 || activity.packageManager.canRequestPackageInstalls()

    private fun requestPermission(result: MethodChannel.Result) {
        if (canInstall()) return result.success(true)
        permissionResult?.success(false)
        permissionResult = result
        try {
            activity.startActivityForResult(
                Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${activity.packageName}"),
                ),
                PERMISSION_REQUEST,
            )
        } catch (error: ActivityNotFoundException) {
            Log.w(TAG, "Configuração indisponível", error)
            permissionResult = null
            result.success(false)
        }
    }

    private fun install(apk: File, result: MethodChannel.Result) {
        if (installResult != null || apk.canonicalFile.parentFile != folder.canonicalFile) {
            return result.error("failed", "Instalação recusada.", null)
        }
        installResult = result
        worker.execute {
            try {
                commit(apk)
            } catch (error: IOException) {
                failToPrepare(apk, error)
            } catch (error: RuntimeException) {
                failToPrepare(apk, error)
            }
        }
    }

    private fun failToPrepare(apk: File, error: Exception) {
        Log.w(TAG, "Falha ao preparar a instalação", error)
        val code = if (folder.usableSpace < apk.length()) "no_space" else "failed"
        main.post { fail(code) }
    }

    private fun commit(apk: File) {
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(activity.packageName)
        params.setSize(apk.length())
        if (Build.VERSION.SDK_INT >= 31) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        val id = packageInstaller.createSession(params)
        packageInstaller.openSession(id).use { session ->
            session.openWrite("vet-plus.apk", 0, apk.length()).use { output ->
                apk.inputStream().use { it.copyTo(output) }
                session.fsync(output)
            }
            // O sistema preenche o resultado, por isso a intenção é mutável.
            val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
            val status = PendingIntent.getBroadcast(
                activity,
                id,
                Intent(statusAction).setPackage(activity.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or mutable,
            )
            session.commit(status.intentSender)
        }
    }

    private fun onStatus(intent: Intent) {
        val status =
            intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
        Log.i(TAG, "Instalação: $status $message")
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> confirm(intent)
            PackageInstaller.STATUS_SUCCESS -> Unit
            PackageInstaller.STATUS_FAILURE_ABORTED -> fail("cancelled")
            PackageInstaller.STATUS_FAILURE_STORAGE -> fail("no_space")
            PackageInstaller.STATUS_FAILURE_CONFLICT,
            PackageInstaller.STATUS_FAILURE_INCOMPATIBLE,
            PackageInstaller.STATUS_FAILURE_INVALID,
            -> fail("incompatible")
            else -> fail("failed")
        }
    }

    /** O Android exige que a pessoa confirme. */
    private fun confirm(status: Intent) {
        val confirmation = if (Build.VERSION.SDK_INT >= 33) {
            status.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
        } else {
            @Suppress("DEPRECATION")
            status.getParcelableExtra(Intent.EXTRA_INTENT)
        }
        try {
            activity.startActivityForResult(confirmation!!, CONFIRM_REQUEST)
        } catch (error: ActivityNotFoundException) {
            Log.w(TAG, "Confirmação indisponível", error)
            fail("failed")
        }
    }

    private fun fail(code: String) {
        installResult?.error(code, null, null)
        installResult = null
    }

    private companion object {
        const val TAG = "AppUpdateChannel"
        const val PERMISSION_REQUEST = 9101
        const val CONFIRM_REQUEST = 9102
        const val CONFIRM_RESULT_DELAY_MS = 1500L
    }
}
