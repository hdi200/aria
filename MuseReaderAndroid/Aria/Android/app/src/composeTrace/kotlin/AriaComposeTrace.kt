package aria.skip

import androidx.compose.runtime.Composer
import androidx.compose.runtime.CompositionTracer
import androidx.compose.runtime.InternalComposeTracingApi

/// -PariaComposeTrace builds only: each recomposed composable becomes a system-trace slice
/// named by the Compose compiler ("Name (File.kt:line)"), so a Perfetto trace shows which
/// views rebuild after a tap. Installed from MainActivity by reflection.
@OptIn(InternalComposeTracingApi::class)
object AriaComposeTrace {
    @JvmStatic
    fun install() {
        Composer.setTracer(object : CompositionTracer {
            // Diagnostic build only: android.os.Trace.beginSection is a cheap no-op
            // when no trace is recording.
            override fun isTraceInProgress(): Boolean = true

            override fun traceEventStart(key: Int, dirty1: Int, dirty2: Int, info: String) {
                android.os.Trace.beginSection(if (info.length > 120) info.substring(0, 120) else info)
            }

            override fun traceEventEnd() {
                android.os.Trace.endSection()
            }
        })
    }
}
