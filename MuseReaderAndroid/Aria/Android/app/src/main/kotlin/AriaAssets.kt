package aria.skip

import android.app.LocaleManager
import android.content.Context
import android.content.res.Resources
import android.os.Build
import android.os.SystemClock
import android.util.Log
import java.io.File
import java.io.InputStream
import java.util.concurrent.ConcurrentHashMap
import skip.foundation.ProcessInfo

/// The iOS app's bundled files, packaged as assets under ios/ (see build.gradle.kts).
/// The shared code asks for them through AppResources (AndroidResourceFiles.swift); each
/// is copied to app storage on first use because the engine and FileManager need file
/// paths. After an app update only the files whose contents changed are copied again
/// (ios-manifest.txt, written by the build, lists each file's size and SHA-256).
object AriaAssetsImpl {
    private const val ROOT = "ios"
    private const val MANIFEST = "ios-manifest.txt"
    private const val TAG = "AriaAssets"
    private val lock = Any()
    private var files: List<String>? = null
    private var refreshed = false
    // One lock per file, so copying the 215 MB sound bank doesn't hold up lookups of other files.
    private val fileLocks = ConcurrentHashMap<String, Any>()
    // Files this process has already checked or copied. A lookup of one of these touches no
    // storage, so views that ask for a resource while drawing never wait on the disk (Play
    // vitals ANR in 1.5.4: File.exists on the main thread from LibraryView's body).
    private val ready = ConcurrentHashMap.newKeySet<String>()

    /// Started once at launch, so the main thread doesn't do the update cleanup, the asset
    /// scan or the copies itself. The first screen waits for the language catalogs, so the
    /// scan and the small files run at normal priority; only the sound bank copy runs in the
    /// background class.
    fun prepareInBackground() {
        val thread = Thread({
            fun prepare(name: String) {
                try {
                    path(name, null)
                } catch (error: Exception) {
                    Log.w(TAG, "could not prepare $name: $error")
                }
            }
            prepare("AriaLocalization.bundle")
            prepare("ScoreTemplates.bundle")
            android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_BACKGROUND)
            prepare("MuseScore_General.sf2")
        }, "AriaAssets")
        thread.isDaemon = true
        thread.start()
    }

    private val context: Context
        get() = ProcessInfo.processInfo.androidContext

    fun preferredLanguageTags(): String {
        // Android resources can move their best match to the front. Use the
        // original preference list because the shared catalog is an asset.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.getSystemService(LocaleManager::class.java)?.let { locales ->
                val application = locales.applicationLocales
                val system = locales.systemLocales.toLanguageTags()
                return if (application.isEmpty) system else "${application.toLanguageTags()},$system"
            }
        }
        return Resources.getSystem().configuration.locales.toLanguageTags()
    }

    /// Copies the resource (a file, or a folder such as ScoreTemplates.bundle) out of the
    /// base APK or install-time soundbank pack and returns its path, or null when there is none. Finds it like Bundle.url:
    /// in `subdirectory`, else at the top, else anywhere (Xcode flattens folders).
    fun path(name: String, subdirectory: String?): String? {
        val assetPath: String
        val assetFiles: List<String>
        synchronized(lock) {
            assetPath = locate(name, subdirectory) ?: return null
            refreshIfUpdated()
            assetFiles = allFiles().filter { it == assetPath || it.startsWith("$assetPath/") }
        }
        for (file in assetFiles) {
            extract(file)
        }
        return File(storageRoot(), assetPath).path
    }

    private fun extract(file: String) {
        if (file in ready) return
        synchronized(fileLocks.getOrPut(file) { Any() }) {
            if (file in ready) return
            val destination = File(storageRoot(), file)
            if (destination.exists()) {
                ready.add(file)
                return
            }
            val started = SystemClock.elapsedRealtime()
            destination.parentFile?.mkdirs()
            val partial = File(destination.path + ".partial")
            context.assets.open("$ROOT/$file").use { input ->
                partial.outputStream().use { output -> input.copyTo(output, 1 shl 20) }
            }
            check(partial.renameTo(destination)) { "Could not finish extracting $file" }
            ready.add(file)
            if (destination.length() >= (1L shl 20)) {
                Log.i(TAG, "extracted $file (${destination.length() shr 20} MB) in ${SystemClock.elapsedRealtime() - started} ms")
            }
        }
    }

    private fun locate(name: String, subdirectory: String?): String? {
        val all = allFiles()
        fun exists(path: String) = all.any { it == path || it.startsWith("$path/") }
        if (!subdirectory.isNullOrEmpty()) {
            val path = "${subdirectory.trimEnd('/')}/$name"
            return if (exists(path)) path else null
        }
        if (exists(name)) return name
        all.firstOrNull { it.endsWith("/$name") }?.let { return it }
        return all.firstOrNull { it.contains("/$name/") }?.let { it.substring(0, it.indexOf("/$name/") + name.length + 1) }
    }

    private fun allFiles(): List<String> {
        files?.let { return it }
        val started = SystemClock.elapsedRealtime()
        // The build's manifest lists every file, so one small read replaces a directory walk
        // of a few hundred AssetManager.list calls (slow on budget phones, and the first
        // screen waits for it). The walk stays as the fallback.
        val listed = try {
            context.assets.open(MANIFEST).use(::readManifest).keys.sorted()
        } catch (error: Exception) {
            emptyList()
        }
        if (listed.isNotEmpty()) {
            files = listed
            Log.i(TAG, "listed ${listed.size} files from the manifest in ${SystemClock.elapsedRealtime() - started} ms")
            return listed
        }
        val result = mutableListOf<String>()
        fun walk(path: String) {
            val children = context.assets.list(if (path.isEmpty()) ROOT else "$ROOT/$path").orEmpty()
            if (children.isEmpty()) {
                if (path.isNotEmpty()) result.add(path)
                return
            }
            for (child in children) walk(if (path.isEmpty()) child else "$path/$child")
        }
        walk("")
        files = result
        Log.i(TAG, "listed ${result.size} files by walking the assets in ${SystemClock.elapsedRealtime() - started} ms")
        return result
    }

    private fun storageRoot(): File = File(context.filesDir, "ios-resources")

    /// Once per process, before the first copy: after an app update, delete the copies whose
    /// file changed in the update (or that can't be checked) and keep the rest.
    private fun refreshIfUpdated() {
        if (refreshed) return
        refreshed = true
        val root = storageRoot()
        val installed = context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime.toString()
        val marker = File(root, ".installed")
        if (marker.exists() && marker.readText() == installed) return

        val current = try {
            context.assets.open(MANIFEST).use(::readManifest)
        } catch (error: Exception) {
            null
        }
        val savedManifest = File(root, ".manifest")
        val previous = if (savedManifest.isFile) savedManifest.inputStream().use(::readManifest) else null
        var kept = 0
        if (current == null || previous == null) {
            root.deleteRecursively()
        } else {
            root.walkBottomUp().forEach { file ->
                val relative = file.relativeTo(root).invariantSeparatorsPath
                if (file == root || relative.startsWith(".")) return@forEach
                if (file.isDirectory) {
                    if (file.list().isNullOrEmpty()) file.delete()
                    return@forEach
                }
                val entry = current[relative]
                if (entry != null && previous[relative] == entry && file.length() == entry.size) {
                    kept++
                } else {
                    file.delete()
                }
            }
        }
        root.mkdirs()
        if (current != null) {
            context.assets.open(MANIFEST).use { input -> savedManifest.outputStream().use { input.copyTo(it) } }
        } else {
            savedManifest.delete()
        }
        marker.writeText(installed)
        Log.i(TAG, "app updated: kept $kept unchanged resource copies")
    }

    private data class Entry(val size: Long, val sha256: String)

    private fun readManifest(input: InputStream): Map<String, Entry> =
        input.bufferedReader().readLines().mapNotNull { line ->
            val parts = line.split('\t')
            val size = parts.getOrNull(1)?.toLongOrNull()
            if (parts.size == 3 && size != null) parts[0] to Entry(size, parts[2]) else null
        }.toMap()
}

/// What Swift calls (AnyDynamicObject reflects on class instances, not on objects).
class AriaAssets {
    fun preferredLanguageTags(): String = AriaAssetsImpl.preferredLanguageTags()

    fun path(name: String, subdirectory: String?): String? = AriaAssetsImpl.path(name, subdirectory)
}
