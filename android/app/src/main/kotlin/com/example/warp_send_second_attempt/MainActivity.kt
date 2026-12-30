package com.example.warp_send_second_attempt

import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
  private val CHANNEL = "warp_send_second_attempt/folder"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
      when (call.method) {
        "openFolder" -> {
          val path = call.argument<String>("path")
          if (path.isNullOrEmpty()) {
            result.error("INVALID_ARGUMENT", "Path is null or empty", null)
          } else {
            result.success(openFolder(path))
          }
        }
        else -> result.notImplemented()
      }
    }
  }

  private fun openFolder(path: String): Boolean {
    return try {
      val directory = File(path)
      if (!directory.exists() || !directory.isDirectory) {
        return false
      }

      val intent = Intent(Intent.ACTION_VIEW)
      val uri: Uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
        FileProvider.getUriForFile(
          this,
          "${applicationContext.packageName}.provider",
          directory,
        )
      } else {
        Uri.fromFile(directory)
      }

      intent.setDataAndType(uri, "resource/folder")
      intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
      intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      startActivity(intent)
      true
    } catch (e: Exception) {
      e.printStackTrace()
      false
    }
  }
}
