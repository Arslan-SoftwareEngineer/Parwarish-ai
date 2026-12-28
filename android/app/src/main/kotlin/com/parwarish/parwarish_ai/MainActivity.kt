package com.parwarish.parwarish_ai

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

/** Hands finished PDF reports to the phone: show, share or save them. */
class MainActivity : FlutterActivity() {
    private var toSave: ByteArray? = null
    private var saved: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "parwarish/pdf").setMethodCallHandler { call, result ->
            val bytes = call.argument<ByteArray>("bytes")
            val name = call.argument<String>("name")
            if (bytes == null || name == null) {
                result.error("missing", "A file and its name are needed", null)
                return@setMethodCallHandler
            }
            try {
                when (call.method) {
                    "open" -> {
                        val uri = keep(bytes, name)
                        startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(uri, PDF).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
                        result.success(true)
                    }
                    "share" -> {
                        val uri = keep(bytes, name)
                        val send = Intent(Intent.ACTION_SEND).setType(PDF).putExtra(Intent.EXTRA_STREAM, uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        send.clipData = ClipData.newRawUri(name, uri)
                        startActivity(Intent.createChooser(send, null))
                        result.success(true)
                    }
                    "save" -> {
                        saved?.success(false)
                        toSave = bytes
                        saved = result
                        val pick = Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(PDF).putExtra(Intent.EXTRA_TITLE, name)
                        try {
                            startActivityForResult(pick, SAVE)
                        } catch (e: ActivityNotFoundException) {
                            finishSave(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (e: ActivityNotFoundException) {
                result.success(false)
            } catch (e: IOException) {
                result.error("file", e.message, null)
            }
        }
    }

    /** Writes the PDF where only this app can reach it, replacing older ones. */
    private fun keep(bytes: ByteArray, name: String): Uri {
        val folder = ReportProvider.folder(this)
        folder.mkdirs()
        folder.listFiles()?.forEach { if (System.currentTimeMillis() - it.lastModified() > DAY) it.delete() }
        File(folder, name).writeBytes(bytes)
        return ReportProvider.uriFor(this, name)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val place = data?.data
        val bytes = toSave
        if (resultCode != Activity.RESULT_OK || place == null || bytes == null) return finishSave(false)
        try {
            val out = contentResolver.openOutputStream(place) ?: return finishSave(false)
            out.use { it.write(bytes) }
            finishSave(true)
        } catch (e: IOException) {
            finishSave(false)
        }
    }

    private fun finishSave(done: Boolean) {
        saved?.success(done)
        saved = null
        toSave = null
    }

    private companion object {
        const val PDF = "application/pdf"
        const val SAVE = 4107
        const val DAY = 24L * 60 * 60 * 1000
    }
}
