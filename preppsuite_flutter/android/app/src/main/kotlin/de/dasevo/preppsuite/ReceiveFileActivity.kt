package de.dasevo.preppsuite

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle

/**
 * Takes a file from another app, "open with" or the share sheet, and hands
 * it to the one [MainActivity] (#533). Shows nothing and is gone at once.
 *
 * Not intent filters on MainActivity itself: another app starts what they
 * name inside its own task, and a second MainActivity is a second engine
 * on the household's database. From here the app's own task comes to the
 * front with what it was doing, or is started.
 */
class ReceiveFileActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val uris = received(intent).take(IncomingFiles.MOST)
        val forward = Intent(this, MainActivity::class.java)
            .setAction(IncomingFiles.ACTION)
            // CLEAR_TOP for a file picker or a camera still open above
            // MainActivity: without it a second MainActivity would go on
            // top of them.
            .addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
        if (uris.isNotEmpty()) {
            // As clip data and not as the intent's data, which Flutter
            // would take for a route. The grant this activity was given
            // ends with it, so it is passed on.
            val clip = ClipData.newRawUri(null, uris.first())
            uris.drop(1).forEach { clip.addItem(ClipData.Item(it)) }
            forward.clipData = clip
            forward.addFlags(
                intent.flags and (
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                    ),
            )
        }
        try {
            startActivity(forward)
        } catch (_: SecurityException) {
            // The other app gave no permission to read. Without the flags
            // the app opens and says that the file cannot be read.
            forward.flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            startActivity(forward)
        }
        finish()
    }

    private fun received(intent: Intent): List<Uri> = when (intent.action) {
        Intent.ACTION_VIEW -> listOfNotNull(intent.data)
        Intent.ACTION_SEND -> listOfNotNull(stream(intent))
        Intent.ACTION_SEND_MULTIPLE -> streams(intent)
        else -> emptyList()
    }

    @Suppress("DEPRECATION")
    private fun stream(intent: Intent): Uri? = runCatching {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
    }.getOrNull()

    @Suppress("DEPRECATION")
    private fun streams(intent: Intent): List<Uri> = runCatching {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
        }
    }.getOrNull().orEmpty().filterNotNull()
}
