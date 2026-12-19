package rau.otavio.vet_plus

import android.app.Activity
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.UUID
import java.util.concurrent.Executors

/**
 * Salva, envia, escolhe e recebe arquivos `.vtp`.
 *
 * Contrato: `contracts/app-interfaces.md` da spec 009. Todo arquivo lido é
 * copiado para o cache; se a leitura falhar, o caminho devolvido não existe e
 * o app mostra a mensagem correspondente.
 */
class HerdFileChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "rau.otavio.vet_plus/herd_file")
    private val folder = File(activity.cacheDir, "herd_files")
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    private var pending: MethodChannel.Result? = null
    private var bytesToSave: ByteArray? = null
    private var shareTargetChosen = false

    /** Arquivo recebido antes de o Dart estar pronto. */
    private var initialPath: String? = null
    private var dartReady = false

    private val shareTargetReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            shareTargetChosen = true
        }
    }
    private val shareTargetAction = "${activity.packageName}.HERD_FILE_SHARED"

    init {
        folder.deleteRecursively()
        folder.mkdirs()
        ContextCompat.registerReceiver(
            activity,
            shareTargetReceiver,
            IntentFilter(shareTargetAction),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        channel.setMethodCallHandler(::onMethodCall)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        activity.unregisterReceiver(shareTargetReceiver)
        worker.shutdown()
    }

    /** Trata um arquivo tocado ou enviado em outro app. */
    fun receive(intent: Intent) {
        val uri = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> streamOf(intent)
            else -> null
        } ?: return
        copyToCache(uri) { path ->
            if (dartReady) channel.invokeMethod("incoming", path) else initialPath = path
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        val uri = data?.data?.takeIf { resultCode == Activity.RESULT_OK }
        when (requestCode) {
            SAVE_REQUEST -> if (uri == null) finish(false) else copyTo(uri)
            PICK_REQUEST -> if (uri == null) finish(null) else copyToCache(uri, ::finish)
            // O aviso do app escolhido pode chegar logo depois do retorno.
            SHARE_REQUEST -> main.postDelayed({ finish(shareTargetChosen) }, SHARE_RESULT_DELAY_MS)
            else -> return false
        }
        return true
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "takeInitial") {
            dartReady = true
            result.success(initialPath)
            initialPath = null
            return
        }
        if (pending != null) {
            result.error("busy", "Outra operação com arquivo está em andamento.", null)
            return
        }
        val (request, intent) = when (call.method) {
            "save" -> {
                bytesToSave = call.argument("bytes")
                SAVE_REQUEST to document(Intent.ACTION_CREATE_DOCUMENT, FILE_TYPE)
                    .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
            }
            "pick" -> PICK_REQUEST to document(Intent.ACTION_OPEN_DOCUMENT, "*/*")
            "share" -> SHARE_REQUEST to shareIntent(
                call.argument<ByteArray>("bytes")!!,
                call.argument<String>("name")!!,
            )
            else -> return result.notImplemented()
        }
        pending = result
        try {
            activity.startActivityForResult(intent, request)
        } catch (error: ActivityNotFoundException) {
            pending = null
            result.error("no_app", error.message, null)
        }
    }

    private fun document(action: String, type: String) =
        Intent(action).addCategory(Intent.CATEGORY_OPENABLE).setType(type)

    private fun shareIntent(bytes: ByteArray, name: String): Intent {
        shareTargetChosen = false
        // O app escolhido pode ler depois; o arquivo sai na próxima abertura.
        val file = File(folder, name).apply { writeBytes(bytes) }
        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.herd_files", file)
        val send = Intent(Intent.ACTION_SEND)
            .setType(FILE_TYPE)
            .putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        send.clipData = ClipData.newRawUri(null, uri)
        // O sistema preenche o app escolhido, por isso a intenção é mutável.
        val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
        val chosen = PendingIntent.getBroadcast(
            activity,
            0,
            Intent(shareTargetAction).setPackage(activity.packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or mutable,
        )
        return Intent.createChooser(send, null, chosen.intentSender)
    }

    private fun copyTo(uri: Uri) {
        val bytes = bytesToSave!!
        bytesToSave = null
        worker.execute {
            val error = try {
                activity.contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes) }
                null
            } catch (error: IOException) {
                error
            } catch (error: RuntimeException) {
                error
            }
            main.post {
                if (error == null) finish(true) else fail(error)
            }
        }
    }

    private fun copyToCache(uri: Uri, onCopied: (String) -> Unit) {
        val target = File(folder, "${UUID.randomUUID()}.vtp")
        worker.execute {
            try {
                activity.contentResolver.openInputStream(uri)!!.use { input ->
                    target.outputStream().use { output ->
                        // Um byte além do limite basta para o arquivo ser recusado.
                        val buffer = ByteArray(64 * 1024)
                        var total = 0
                        while (total <= MAX_BYTES) {
                            val read = input.read(buffer)
                            if (read < 0) break
                            output.write(buffer, 0, read)
                            total += read
                        }
                    }
                }
            } catch (_: IOException) {
                target.delete()
            } catch (_: RuntimeException) {
                target.delete()
            }
            main.post { onCopied(target.path) }
        }
    }

    private fun finish(value: Any?) {
        pending?.success(value)
        pending = null
    }

    private fun fail(error: Exception) {
        pending?.error("write_failed", error.message, null)
        pending = null
    }

    private fun streamOf(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

    private companion object {
        const val SAVE_REQUEST = 9001
        const val PICK_REQUEST = 9002
        const val SHARE_REQUEST = 9003
        const val SHARE_RESULT_DELAY_MS = 500L
        const val FILE_TYPE = "application/octet-stream"
        const val MAX_BYTES = 50 * 1024 * 1024
    }
}
