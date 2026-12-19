package aria.skip

import android.os.Build
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityManager
import androidx.annotation.Keep
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.setProgress
import androidx.compose.ui.semantics.stateDescription
import skip.foundation.ProcessInfo
import skip.ui.UIApplication

/// TalkBack for the shared AriaAccessibilityAnnouncer.swift, which speaks what only shows on
/// the score (a new selection, an undo) or in a banner, as iOS does with VoiceOver.
@Keep
class AriaAccessibility {
    private val manager: AccessibilityManager?
        get() = ProcessInfo.processInfo.androidContext.getSystemService(AccessibilityManager::class.java)

    /// TalkBack (or another screen reader that explores by touch) is on.
    fun isScreenReaderRunning(): Boolean {
        val manager = manager ?: return false
        return manager.isEnabled && manager.isTouchExplorationEnabled
    }

    /// An announcement event. Android 16 deprecates it in favour of live regions and state
    /// descriptions, but a live region needs a visible view that TalkBack would also stop on
    /// when swiping through the screen. TalkBack still speaks the event.
    ///
    /// `queued` false interrupts what TalkBack is saying first, like iOS's default, so
    /// stepping quickly through notes speaks only the latest. true lets TalkBack finish.
    @Suppress("DEPRECATION")
    fun announce(message: String, queued: Boolean) {
        val manager = manager ?: return
        if (!manager.isEnabled || message.isEmpty()) return
        if (!queued) manager.interrupt()
        val event = if (Build.VERSION.SDK_INT >= 30) {
            AccessibilityEvent(AccessibilityEvent.TYPE_ANNOUNCEMENT)
        } else {
            AccessibilityEvent.obtain(AccessibilityEvent.TYPE_ANNOUNCEMENT)
        }
        // Through the window's root, as View.announceForAccessibility does, so the event
        // carries the window and TalkBack treats it as this app's.
        val root = UIApplication.shared.androidActivity?.window?.decorView
        if (root != null) {
            root.onInitializeAccessibilityEvent(event)
        } else {
            event.className = javaClass.name
            event.packageName = ProcessInfo.processInfo.androidContext.packageName
        }
        event.text.add(message)
        val parent = root?.parent
        if (parent != null) {
            parent.requestSendAccessibilityEvent(root, event)
        } else {
            manager.sendAccessibilityEvent(event)
        }
    }
}

/// `running`: an accessibility service is on, perhaps Voice Access. `talkBack`: one that explores by touch.
internal data class ScreenReader(val running: Boolean, val talkBack: Boolean)

@Composable
internal fun rememberScreenReader(): ScreenReader {
    val context = LocalContext.current
    val manager = remember(context) { context.getSystemService(AccessibilityManager::class.java) }
    fun now() = ScreenReader(manager?.isEnabled == true, manager?.isEnabled == true && manager.isTouchExplorationEnabled)
    var reader by remember(manager) { mutableStateOf(now()) }
    DisposableEffect(manager) {
        val running = AccessibilityManager.AccessibilityStateChangeListener { reader = now() }
        val touch = AccessibilityManager.TouchExplorationStateChangeListener { reader = now() }
        manager?.addAccessibilityStateChangeListener(running)
        manager?.addTouchExplorationStateChangeListener(touch)
        reader = now()
        onDispose {
            manager?.removeAccessibilityStateChangeListener(running)
            manager?.removeTouchExplorationStateChangeListener(touch)
        }
    }
    return reader
}

/// "Selected" on the Edit tool that is on, like `selected = on`, but as a state: Compose announces
/// a tab that becomes selected, which cut off the new note's name when a piano key or drum pad
/// switched Select to Note.
@Composable
internal fun Modifier.quietlySelected(on: Boolean): Modifier {
    val word = stringResource(androidx.compose.ui.R.string.selected)
    return semantics { if (on) stateDescription = word }
}

/// The score pages' one TalkBack element (`pageAccessibilitySummary` in ScoreReaderView.swift):
/// Skip has no accessibilityAction or accessibilityAdjustableAction, so the semantics are set
/// here. Double-tapping shows or hides the controls. In Page Turn it is a slider whose value is
/// the page: swiping up or down (or the volume keys) turns the page, as on iOS.
///
/// `send` gets "activate", "next" or "previous".
@Keep
class AriaPageSummary(private val send: (String) -> String) : skip.ui.ContentModifier {
    private var label by mutableStateOf("")
    private var value by mutableStateOf("")
    private var page by mutableStateOf(0)
    private var pageCount by mutableStateOf(0)
    private var turnsPages by mutableStateOf(false)
    private var hidden by mutableStateOf(true)

    fun update(label: String, value: String, page: Int, pageCount: Int, turnsPages: Boolean, hidden: Boolean) {
        this.label = label
        this.value = value
        this.page = page
        this.pageCount = pageCount
        this.turnsPages = turnsPages
        this.hidden = hidden
    }

    override fun modify(view: skip.ui.View): skip.ui.View = view.composeModifier { modifier ->
        modifier.composed {
            if (hidden) return@composed Modifier
            val label = label
            val value = value
            val page = page
            val pageCount = pageCount
            val turnsPages = turnsPages
            Modifier.semantics {
                contentDescription = label
                if (value.isNotEmpty()) stateDescription = value
                onClick {
                    send("activate")
                    true
                }
                if (turnsPages && pageCount > 1) {
                    // One step per page, so TalkBack's scroll forward and backward ask for the
                    // next or previous page. A spread turns two pages: only the direction counts.
                    progressBarRangeInfo = ProgressBarRangeInfo(
                        page.toFloat().coerceIn(0f, (pageCount - 1).toFloat()),
                        0f..(pageCount - 1).toFloat(),
                        steps = (pageCount - 2).coerceAtLeast(0)
                    )
                    setProgress { target ->
                        when {
                            target > page -> send("next")
                            target < page -> send("previous")
                        }
                        true
                    }
                }
            }
        }
    }
}
