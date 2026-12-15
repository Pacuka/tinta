package app.zan1456.folio.backup

import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore

/**
 * Automatic settings backup on Android (lib/helpers/auto_backup.dart): one
 * JSON file in Downloads/Tinta, written through MediaStore, so no storage
 * permission is needed and the file stays on the phone after the app is
 * removed. The file's Uri is remembered to overwrite the same file later.
 * Android 10+ only (MediaStore.Downloads); older phones keep the manual file.
 */
object AutoBackupFile {
    private const val PREFS = "tinta_auto_backup"
    private const val KEY_URI = "uri"
    private const val NAME = "tinta-mentes-auto.json"

    fun supported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    fun write(context: Context, json: String): Boolean {
        if (!supported()) return false
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val resolver = context.contentResolver
        val bytes = json.toByteArray(Charsets.UTF_8)

        prefs.getString(KEY_URI, null)?.let { saved ->
            try {
                resolver.openOutputStream(Uri.parse(saved), "wt")?.use {
                    it.write(bytes)
                    return true
                }
            } catch (_: Exception) {
                // deleted by the user or not ours any more: make a new one
            }
        }

        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, NAME)
            put(MediaStore.Downloads.MIME_TYPE, "application/json")
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/Tinta")
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values) ?: return false
        resolver.openOutputStream(uri, "wt")?.use { it.write(bytes) } ?: return false
        prefs.edit().putString(KEY_URI, uri.toString()).apply()
        return true
    }

    fun delete(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val saved = prefs.getString(KEY_URI, null) ?: return true
        try {
            context.contentResolver.delete(Uri.parse(saved), null, null)
        } catch (_: Exception) {
        }
        prefs.edit().remove(KEY_URI).apply()
        return true
    }
}
