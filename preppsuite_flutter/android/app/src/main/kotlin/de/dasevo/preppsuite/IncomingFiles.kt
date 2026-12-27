package de.dasevo.preppsuite

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * The files [ReceiveFileActivity] handed over, until Dart asks for them
 * (#533).
 *
 * Only collected here. The app may have been started by the file and Dart
 * not be running yet, or the app may be locked; `incoming_files.dart`
 * fetches with `take` when it can ask about them.
 */
class IncomingFiles(private val activity: Activity) {
    companion object {
        const val ACTION = "de.dasevo.preppsuite.action.RECEIVE_FILES"

        /** As many as `IncomingFiles.most` in Dart. */
        const val MOST = 20

        private const val CHANNEL = "preppsuite/incoming"
    }

    private val waiting = mutableListOf<Uri>()
    private var channel: MethodChannel? = null

    /** Off the main thread: a provider may have to ask a server for a name. */
    private var names: ExecutorService? = null

    fun attach(messenger: BinaryMessenger) {
        names = Executors.newSingleThreadExecutor()
        channel = MethodChannel(messenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "take" -> take(result)
                    "keep" -> result.success(keep(call.argument<String>("uri")!!))
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun detach() {
        channel?.setMethodCallHandler(null)
        channel = null
        names?.shutdown()
        names = null
    }

    /**
     * Takes what [intent] carries, when it comes from [ReceiveFileActivity].
     *
     * Checked here and not there: MainActivity is the launcher's and so
     * open to every app, which can send it this intent as well. Only
     * `content://`, because behind a `file://` could be the app's own
     * database, and nothing from the app's own providers for the same
     * reason: another app has no business handing it its own files.
     */
    fun receive(intent: Intent?) {
        if (intent?.action != ACTION) return
        // Reopened from the list of recent apps, with the intent of days ago.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val clip = intent.clipData ?: return
        for (index in 0 until clip.itemCount) {
            if (waiting.size >= MOST) break
            val uri = clip.getItemAt(index).uri ?: continue
            if (uri.scheme != ContentResolver.SCHEME_CONTENT || isOwn(uri)) continue
            waiting.add(uri)
        }
        if (waiting.isNotEmpty()) channel?.invokeMethod("arrived", null)
    }

    private fun isOwn(uri: Uri): Boolean {
        // "10@authority" names a provider of another user of the device.
        val authority = uri.authority?.substringAfterLast('@') ?: return true
        val provider = activity.packageManager.resolveContentProvider(authority, 0)
        return provider?.packageName == activity.packageName
    }

    private fun take(result: MethodChannel.Result) {
        val files = waiting.toList()
        waiting.clear()
        names?.execute {
            val described = files.map {
                mapOf("location" to it.toString(), "name" to name(it))
            }
            activity.runOnUiThread { result.success(described) }
        }
    }

    /**
     * What the other app calls the file. Without an extension the type it
     * claims gives one: a CSV or a Markdown file has no signature to be
     * known by.
     */
    private fun name(uri: Uri): String {
        val resolver = activity.contentResolver
        val name = runCatching {
            resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst() && !it.isNull(0)) it.getString(0) else null
            }
        }.getOrNull() ?: uri.lastPathSegment.orEmpty()
        if (name.contains('.')) return name
        val type = runCatching { resolver.getType(uri) }.getOrNull()
        // "Some bytes", for which Android would answer ".bin".
        if (type == "application/octet-stream") return name
        val extension = MimeTypeMap.getSingleton().getExtensionFromMimeType(type)
        return if (extension == null) name else "$name.$extension"
    }

    /**
     * Makes the permission on [uri] outlast the app, and answers whether
     * that worked. The Files app allows it now and then, a messenger does
     * not; then Dart copies the file.
     */
    private fun keep(uri: String): Boolean = runCatching {
        activity.contentResolver.takePersistableUriPermission(
            Uri.parse(uri),
            Intent.FLAG_GRANT_READ_URI_PERMISSION,
        )
    }.isSuccess
}
