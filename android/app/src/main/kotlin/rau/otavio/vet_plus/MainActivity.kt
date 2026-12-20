package rau.otavio.vet_plus

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private lateinit var herdFiles: HerdFileChannel
    private lateinit var appUpdate: AppUpdateChannel
    private lateinit var appearance: AppearanceChannel

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        herdFiles = HerdFileChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        appUpdate = AppUpdateChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        appearance = AppearanceChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Uma atividade recriada ou reaberta pelos recentes traz de novo o
        // arquivo que já foi tratado.
        val fromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !fromHistory) {
            herdFiles.receive(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        herdFiles.receive(intent)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!herdFiles.onActivityResult(requestCode, resultCode, data) &&
            !appUpdate.onActivityResult(requestCode)
        ) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onDestroy() {
        herdFiles.dispose()
        appUpdate.dispose()
        appearance.dispose()
        super.onDestroy()
    }
}
