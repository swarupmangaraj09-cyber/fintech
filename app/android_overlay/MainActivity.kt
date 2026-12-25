package __PACKAGE__

import android.Manifest
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Reads bank messages for the app. Only messages whose sender contains one of the bank
// names the app passes in are returned. The text of every other message is never read.
class MainActivity : FlutterActivity() {
    private val channelName = "fm/sms"
    private val permissionCode = 4711
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(granted())
                "request" -> request(result)
                "read" -> {
                    val headers = call.argument<List<String>>("headers") ?: emptyList()
                    val since = (call.argument<Number>("sinceMs") ?: 0).toLong()
                    read(headers, since, result)
                }
                "dir" -> result.success(filesDir.absolutePath)
                else -> result.notImplemented()
            }
        }
    }

    private fun granted(): Boolean =
        checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED

    private fun request(result: MethodChannel.Result) {
        if (granted()) {
            result.success(true)
            return
        }
        if (pending != null) {
            result.error("busy", "A permission question is already open", null)
            return
        }
        pending = result
        requestPermissions(arrayOf(Manifest.permission.READ_SMS), permissionCode)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionCode) {
            pending?.success(grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED)
            pending = null
        }
    }

    private fun read(headers: List<String>, sinceMs: Long, result: MethodChannel.Result) {
        if (!granted()) {
            result.error("denied", "Message permission is not given", null)
            return
        }
        val wanted = headers.map { it.uppercase() }
        Thread {
            try {
                val out = ArrayList<Map<String, Any>>()
                val cursor = contentResolver.query(
                    Uri.parse("content://sms/inbox"),
                    arrayOf("_id", "address", "date", "body"),
                    "date >= ?",
                    arrayOf(sinceMs.toString()),
                    "date DESC"
                )
                cursor?.use {
                    val iId = it.getColumnIndexOrThrow("_id")
                    val iAddr = it.getColumnIndexOrThrow("address")
                    val iDate = it.getColumnIndexOrThrow("date")
                    val iBody = it.getColumnIndexOrThrow("body")
                    while (it.moveToNext() && out.size < 20000) {
                        val addr = it.getString(iAddr) ?: continue
                        val up = addr.uppercase()
                        // Look at the body only when the sender is one of the banks.
                        if (wanted.none { w -> up.contains(w) }) continue
                        out.add(
                            mapOf(
                                "id" to it.getLong(iId),
                                "address" to addr,
                                "date" to it.getLong(iDate),
                                "body" to (it.getString(iBody) ?: "")
                            )
                        )
                    }
                }
                runOnUiThread { result.success(out) }
            } catch (e: Exception) {
                runOnUiThread { result.error("read_failed", e.message, null) }
            }
        }.start()
    }
}
