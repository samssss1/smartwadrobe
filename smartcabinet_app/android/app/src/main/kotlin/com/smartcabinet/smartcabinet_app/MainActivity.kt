package com.smartcabinet.smartcabinet_app

import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricPrompt
import android.hardware.fingerprint.FingerprintManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.CancellationSignal
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.IOException

class MainActivity : FlutterActivity() {
    companion object {
        private const val DOWNLOADS_CHANNEL = "com.smartcabinet.app/downloads"
        private const val BIOMETRICS_CHANNEL = "com.smartcabinet.app/biometrics"
    }

    private var biometricCancelSignal: CancellationSignal? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOADS_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "saveToDownloads") {
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                    val bytes = call.argument<ByteArray>("bytes")

                    if (fileName.isNullOrBlank() || bytes == null) {
                        result.error("INVALID_ARGS", "fileName dan bytes wajib diisi", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val savedLocation = saveBytesToPublicDownloads(fileName, mimeType, bytes)
                        result.success(savedLocation)
                    } catch (e: Exception) {
                        result.error("SAVE_FAILED", e.localizedMessage ?: "Gagal menyimpan file", null)
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BIOMETRICS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkBiometricCapability" -> {
                        result.success(mapOf("hasFingerprint" to hasEnrolledFingerprint()))
                    }
                    "authenticateFingerprint" -> {
                        val title = call.argument<String>("title") ?: "Masuk Cepat Smart Wardrobe"
                        val subtitle = call.argument<String>("subtitle") ?: "Sentuh sensor sidik jari Anda"
                        val fallbackLabel = call.argument<String>("fallbackLabel") ?: "Gunakan Face ID"
                        authenticateNativeFingerprint(title, subtitle, fallbackLabel, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun hasEnrolledFingerprint(): Boolean {
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)) {
            return false
        }
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val fm = getSystemService(Context.FINGERPRINT_SERVICE) as? FingerprintManager
                fm != null && fm.isHardwareDetected && fm.hasEnrolledFingerprints()
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun authenticateNativeFingerprint(
        title: String,
        subtitle: String,
        fallbackLabel: String,
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P || !hasEnrolledFingerprint()) {
            result.success("use_face_id")
            return
        }

        var replied = false
        fun replyOnce(status: String) {
            if (!replied) {
                replied = true
                runOnUiThread { result.success(status) }
            }
        }

        try {
            biometricCancelSignal?.cancel()
            val cancelSignal = CancellationSignal()
            biometricCancelSignal = cancelSignal

            val executor = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                mainExecutor
            } else {
                java.util.concurrent.Executors.newSingleThreadExecutor()
            }

            val prompt = BiometricPrompt.Builder(this)
                .setTitle(title)
                .setSubtitle(subtitle)
                .setNegativeButton(fallbackLabel, executor) { _, _ ->
                    replyOnce("use_face_id")
                }
                .build()

            prompt.authenticate(
                cancelSignal,
                executor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(res: BiometricPrompt.AuthenticationResult?) {
                        replyOnce("authenticated")
                    }

                    override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                        if (errorCode == BiometricPrompt.BIOMETRIC_ERROR_HW_NOT_PRESENT ||
                            errorCode == BiometricPrompt.BIOMETRIC_ERROR_NO_BIOMETRICS ||
                            errorCode == BiometricPrompt.BIOMETRIC_ERROR_HW_UNAVAILABLE
                        ) {
                            replyOnce("use_face_id")
                        } else {
                            replyOnce("cancelled")
                        }
                    }
                }
            )
        } catch (_: Exception) {
            replyOnce("use_face_id")
        }
    }

    private fun saveBytesToPublicDownloads(
        fileName: String,
        mimeType: String,
        bytes: ByteArray
    ): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IOException("Tidak dapat membuat entri MediaStore Downloads")

            try {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IOException("Gagal membuka OutputStream untuk MediaStore Downloads")

                val doneValues = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(uri, doneValues, null, null)
                return "Download/$fileName"
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        } else {
            @Suppress("DEPRECATION")
            val downloadsDir =
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
            if (!downloadsDir.exists() && !downloadsDir.mkdirs()) {
                throw IOException("Folder Download tidak dapat diakses")
            }

            var targetFile = File(downloadsDir, fileName)
            if (targetFile.exists()) {
                val dotIndex = fileName.lastIndexOf('.')
                val base = if (dotIndex > 0) fileName.substring(0, dotIndex) else fileName
                val ext = if (dotIndex > 0) fileName.substring(dotIndex) else ""
                var counter = 1
                while (targetFile.exists()) {
                    targetFile = File(downloadsDir, "${base}_($counter)$ext")
                    counter++
                }
            }

            FileOutputStream(targetFile).use { stream ->
                stream.write(bytes)
                stream.flush()
            }

            MediaScannerConnection.scanFile(
                applicationContext,
                arrayOf(targetFile.absolutePath),
                arrayOf(mimeType),
                null
            )
            return "Download/${targetFile.name}"
        }
    }
}
