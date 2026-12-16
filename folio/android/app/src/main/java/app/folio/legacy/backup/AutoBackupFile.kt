package app.zan1456.folio.backup

import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.util.Base64
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/**
 * Automatic settings backup on Android (lib/helpers/auto_backup.dart): one
 * encrypted file in Documents/Tinta, written through MediaStore, so no
 * storage permission is needed and the file stays on the phone after the
 * app is removed. The file's Uri is remembered to overwrite the same file.
 *
 * Encrypted with AES-GCM; the key comes from the KRÉTA account (school +
 * user name, see AutoBackup.passphrase), so only Tinta with the same
 * account opens it, other apps and people see noise.
 * File: "TINTAENC1\n" + base64(salt 16 | iv 12 | ciphertext).
 * Android 10+ only; older phones keep the manual file.
 */
object AutoBackupFile {
    private const val PREFS = "tinta_auto_backup"
    private const val KEY_URI = "uri_documents"
    private const val OLD_KEY_URI = "uri" // 1.9 test builds: Downloads/Tinta
    // the Kamu test app keeps its own file, never mixed up with the real one
    private fun name(context: Context) =
        if (context.packageName.endsWith(".kamu")) "tinta-kamu-mentes-auto.tinta"
        else "tinta-mentes-auto.tinta"
    private const val MAGIC = "TINTAENC1\n"
    private const val ITERATIONS = 120_000

    fun supported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    private fun key(pass: String, salt: ByteArray): SecretKeySpec {
        val spec = PBEKeySpec(pass.toCharArray(), salt, ITERATIONS, 256)
        val raw = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
            .generateSecret(spec).encoded
        return SecretKeySpec(raw, "AES")
    }

    fun encrypt(json: String, pass: String): String {
        val random = SecureRandom()
        val salt = ByteArray(16).also { random.nextBytes(it) }
        val iv = ByteArray(12).also { random.nextBytes(it) }
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key(pass, salt), GCMParameterSpec(128, iv))
        val body = cipher.doFinal(json.toByteArray(Charsets.UTF_8))
        return MAGIC + Base64.encodeToString(salt + iv + body, Base64.NO_WRAP)
    }

    /** The JSON, or null when it is not ours or the account differs. */
    fun decrypt(text: String, pass: String): String? {
        if (!text.startsWith(MAGIC)) return null
        return try {
            val all = Base64.decode(text.substring(MAGIC.length).trim(), Base64.NO_WRAP)
            val salt = all.copyOfRange(0, 16)
            val iv = all.copyOfRange(16, 28)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, key(pass, salt), GCMParameterSpec(128, iv))
            String(cipher.doFinal(all.copyOfRange(28, all.size)), Charsets.UTF_8)
        } catch (_: Exception) {
            null
        }
    }

    fun write(context: Context, json: String, pass: String): Boolean {
        if (!supported()) return false
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val resolver = context.contentResolver
        val bytes = encrypt(json, pass).toByteArray(Charsets.UTF_8)

        // the plain copy of the test builds in Downloads goes away
        prefs.getString(OLD_KEY_URI, null)?.let { old ->
            try {
                resolver.delete(Uri.parse(old), null, null)
            } catch (_: Exception) {
            }
            prefs.edit().remove(OLD_KEY_URI).apply()
        }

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
            put(MediaStore.MediaColumns.DISPLAY_NAME, name(context))
            put(MediaStore.MediaColumns.MIME_TYPE, "application/octet-stream")
            put(MediaStore.MediaColumns.RELATIVE_PATH,
                Environment.DIRECTORY_DOCUMENTS + "/Tinta")
        }
        val collection = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val uri = resolver.insert(collection, values) ?: return false
        resolver.openOutputStream(uri, "wt")?.use { it.write(bytes) } ?: return false
        prefs.edit().putString(KEY_URI, uri.toString()).apply()
        return true
    }

    /**
     * After a reinstall the user picked the old file and it opened with this
     * account: keep writing that one (no second copy). The new install's own
     * copy, if it made one meanwhile, is removed.
     */
    fun adopt(context: Context, uri: String): Boolean {
        if (uri.isEmpty()) return false
        val parsed = Uri.parse(uri)
        try {
            context.contentResolver.takePersistableUriPermission(parsed,
                android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    android.content.Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        } catch (_: Exception) {
            return false // no lasting write access: keep our own file
        }
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.getString(KEY_URI, null)?.let { own ->
            if (own != uri) {
                try {
                    context.contentResolver.delete(Uri.parse(own), null, null)
                } catch (_: Exception) {
                }
            }
        }
        prefs.edit().putString(KEY_URI, uri).apply()
        return true
    }

    fun delete(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        for (k in listOf(KEY_URI, OLD_KEY_URI)) {
            val saved = prefs.getString(k, null) ?: continue
            try {
                val u = Uri.parse(saved)
                if (android.provider.DocumentsContract.isDocumentUri(context, u)) {
                    android.provider.DocumentsContract.deleteDocument(context.contentResolver, u)
                } else {
                    context.contentResolver.delete(u, null, null)
                }
            } catch (_: Exception) {
            }
            prefs.edit().remove(k).apply()
        }
        return true
    }
}
