package aria.skip

import skip.lib.*
import skip.model.*
import skip.foundation.*
import skip.ui.*

import android.Manifest
import android.app.Application
import android.graphics.Color as AndroidColor
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.SystemBarStyle
import androidx.activity.ComponentActivity
import androidx.appcompat.app.AppCompatActivity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.platform.LocalContext
import androidx.compose.material3.MaterialTheme
import androidx.core.app.ActivityCompat

internal val logger: SkipLogger = SkipLogger(subsystem = "aria.skip", category = "AriaSkip")

private typealias AppRootView = AriaSkipRootView
private typealias AppDelegate = AriaSkipAppDelegate

/// AndroidAppMain is the `android.app.Application` entry point, and must match `application android:name` in the AndroidMainfest.xml file.
open class AndroidAppMain: Application {
    constructor() {
    }

    override fun onCreate() {
        super.onCreate()
        // Aria: Android 13 and later point TMPDIR at the app's cache folder; 12 and earlier
        // leave it unset, and FileManager.temporaryDirectory then falls back to /tmp, which
        // apps can't write, so every export failed (hdi200/aria#7). Set it the way 13 does,
        // before any Swift or Qt code reads it.
        android.system.Os.setenv("TMPDIR", cacheDir.absolutePath, false)
        // Aria: load Qt Core here so its JNI_OnLoad runs (Qt needs the Java VM). The render
        // core (libaria_engine.so) then loads with the Swift code that links it. Loaded from
        // Kotlin because System.loadLibrary must be called from an app class.
        System.loadLibrary("Qt6Core_arm64-v8a")
        logger.info("starting app")
        ProcessInfo.launch(applicationContext)
        // Aria: copy the bundled files off the main thread before the first screen asks for them.
        AriaAssetsImpl.prepareInBackground()
        AppDelegate.shared.onInit()
    }

    companion object {
    }
}

/// AndroidAppMain is initial `androidx.appcompat.app.AppCompatActivity`, and must match `activity android:name` in the AndroidMainfest.xml file.
open class MainActivity: AppCompatActivity {
    private val documentCameraLauncher = registerForActivityResult(
        androidx.activity.result.contract.ActivityResultContracts.StartIntentSenderForResult()
    ) { result ->
        AriaDocumentCameraFlow.handleResult(this, result.resultCode, result.data)
    }

    fun launchDocumentCamera(sender: android.content.IntentSender) {
        documentCameraLauncher.launch(androidx.activity.result.IntentSenderRequest.Builder(sender).build())
    }

    // Aria: the device's camera app, when Play services' document scanner can't open.
    private val cameraAppLauncher = registerForActivityResult(
        androidx.activity.result.contract.ActivityResultContracts.TakePicture()
    ) { saved ->
        AriaDocumentCameraFlow.handleCameraAppResult(saved)
    }

    fun launchCameraApp(output: android.net.Uri) {
        cameraAppLauncher.launch(output)
    }

    constructor() {
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        logger.info("starting activity")
        // Aria: local profiling builds only (-PariaComposeTrace, src/composeTrace).
        if (BuildConfig.ARIA_COMPOSE_TRACE) {
            Class.forName("aria.skip.AriaComposeTrace").getMethod("install").invoke(null)
        }
        // Aria: a score opened from another app; Skip's onOpenURL reads this intent.
        // Recreated (a language change, or restored after the process was killed): Android
        // hands back the original open-with intent, whose content:// link was already
        // copied and opened. Don't open it again; Swift can't read that link anyway.
        intent = if (savedInstanceState == null) AriaOpenWith.prepare(this, intent) else android.content.Intent(android.content.Intent.ACTION_MAIN)
        UIApplication.launch(this)
        enableEdgeToEdge()

        setContent {
            val saveableStateHolder = rememberSaveableStateHolder()
            saveableStateHolder.SaveableStateProvider(true) {
                PresentationRootView(ComposeContext())
                SideEffect { saveableStateHolder.removeState(true) }
            }
        }

        AppDelegate.shared.onLaunch()

        // Example of requesting permissions on startup.
        // These must match the permissions in the AndroidManifest.xml file.
        //let permissions = listOf(
        //    Manifest.permission.ACCESS_COARSE_LOCATION,
        //    Manifest.permission.ACCESS_FINE_LOCATION
        //    Manifest.permission.CAMERA,
        //    Manifest.permission.WRITE_EXTERNAL_STORAGE,
        //)
        //let requestTag = 1
        //ActivityCompat.requestPermissions(self, permissions.toTypedArray(), requestTag)
    }

    // Aria: a score opened from another app while Aria is running (launchMode singleTask).
    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(AriaOpenWith.prepare(this, intent) ?: intent)
    }

    override fun onStart() {
        logger.info("onStart")
        super.onStart()
    }

    override fun onResume() {
        super.onResume()
        AppDelegate.shared.onResume()
    }

    override fun onPause() {
        super.onPause()
        AppDelegate.shared.onPause()
    }

    override fun onStop() {
        super.onStop()
        AppDelegate.shared.onStop()
    }

    override fun onDestroy() {
        super.onDestroy()
        AppDelegate.shared.onDestroy()
    }

    override fun onLowMemory() {
        super.onLowMemory()
        AppDelegate.shared.onLowMemory()
    }

    // Aria: touch-to-screen latency marker. Only while a system trace is recording, each
    // finger-down leaves a trace slice saying how long ago the touch happened, so a trace can
    // measure finger-down → new frame on screen (see AndroidTraceMarker.swift). Costs one
    // boolean check otherwise. Trace.isEnabled() exists only from Android 10 (API 29); on
    // Android 9 calling it threw NoSuchMethodError on every touch, so check the version first.
    override fun dispatchTouchEvent(ev: android.view.MotionEvent): Boolean {
        if (ev.actionMasked == android.view.MotionEvent.ACTION_DOWN &&
            android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q &&
            android.os.Trace.isEnabled()) {
            val delayMs = android.os.SystemClock.uptimeMillis() - ev.eventTime
            android.os.Trace.beginSection("aria:touch-down delay=$delayMs")
            android.os.Trace.endSection()
        }
        return super.dispatchTouchEvent(ev)
    }

    override fun onRestart() {
        logger.info("onRestart")
        super.onRestart()
    }

    override fun onSaveInstanceState(outState: android.os.Bundle) {
        super.onSaveInstanceState(outState)
        // Aria: drop the Compose state of presented screens (the reader, sheets). Skip saves
        // most of it as keys into an in-memory map that a new process can't restore, and the
        // system re-saves entries no new dialog claims, so the Bundle grew on each trip to
        // the background until it passed the binder limit (TransactionTooLargeException in
        // Play, version 6). Screens restore from their initial state, as on iOS.
        outState.getBundle("androidx.lifecycle.BundlableSavedStateRegistry.key")?.let { registry ->
            registry.keySet().filter { it.startsWith("SaveableStateRegistry:Dialog:") }.forEach(registry::remove)
        }
        if (BuildConfig.DEBUG) {
            val parcel = android.os.Parcel.obtain()
            try {
                parcel.writeBundle(outState)
                logger.info("saved state: ${parcel.dataSize()} bytes")
            } finally {
                parcel.recycle()
            }
        }
    }

    override fun onRestoreInstanceState(bundle: android.os.Bundle) {
        // Usually you restore your state in onCreate(). It is possible to restore it in onRestoreInstanceState() as well, but not very common. (onRestoreInstanceState() is called after onStart(), whereas onCreate() is called before onStart().
        logger.info("onRestoreInstanceState")
        super.onRestoreInstanceState(bundle)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: kotlin.Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        logger.info("onRequestPermissionsResult: ${requestCode}")
    }

    @Deprecated("Aria's document picker uses the activity result callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        AriaDocumentPickerImpl.handleResult(this, requestCode, resultCode, data)
    }

    companion object {
    }
}

@Composable
internal fun SyncSystemBarsWithTheme() {
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f

    val transparent = AndroidColor.TRANSPARENT
    val style = if (dark) {
        SystemBarStyle.dark(transparent)
    } else {
        SystemBarStyle.light(transparent, transparent)
    }

    val activity = LocalContext.current as? ComponentActivity
    DisposableEffect(style) {
        activity?.enableEdgeToEdge(
            statusBarStyle = style,
            navigationBarStyle = style
        )
        onDispose { }
    }
}

@Composable
internal fun PresentationRootView(context: ComposeContext) {
    val colorScheme = if (isSystemInDarkTheme()) ColorScheme.dark else ColorScheme.light
    PresentationRoot(defaultColorScheme = colorScheme, context = context) { ctx ->
        SyncSystemBarsWithTheme()
        val contentContext = ctx.content()
        Box(modifier = ctx.modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            AppRootView().Compose(context = contentContext)
        }
    }
}
