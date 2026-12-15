// ARIA PATCH: a `ScrollViewReader` proxy that works whenever it is used.
package skip.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.remember
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos

/**
 * Skip built the proxy from the scroll action known while the reader composed. A list registers its
 * action only after that, so a proxy captured by `.task` or `.onAppear` never scrolled, and a later
 * one worked only if something else happened to rebuild the reader.
 *
 * This one looks the action up when it is used. A scroll asked for before the list is there is kept
 * (the newest one), and runs once the list has been laid out, as on iOS. The reader no longer
 * rebuilds its content when the list registers.
 */
@Composable
internal fun rememberAriaScrollProxy(scrollToID: State<Preference<ScrollToIDAction>>): ScrollViewProxy {
    val target = remember(scrollToID) { AriaScrollTarget(scrollToID) }
    LaunchedEffect(target) {
        snapshotFlow { scrollToID.value.reduced.key }.collect { key ->
            if (key != null && target.waiting != null) {
                withFrameNanos { } // The list knows its items after its first layout.
                target.runWaiting()
            }
        }
    }
    return target.proxy
}

private class AriaScrollTarget(private val scrollToID: State<Preference<ScrollToIDAction>>) {
    var waiting: ((ScrollToIDAction) -> Unit)? = null

    val proxy = ScrollViewProxy(
        scrollToID = { id -> scroll { it.action(id) } },
        scrollToIDAnchored = { id, anchor ->
            scroll { target -> target.anchoredAction?.invoke(id, anchor) ?: target.action(id) }
        }
    )

    private fun scroll(request: (ScrollToIDAction) -> Unit) {
        val action = scrollToID.value.reduced
        if (action.key != null) {
            waiting = null
            request(action)
        } else {
            waiting = request
        }
    }

    fun runWaiting() {
        waiting?.let { scroll(it) }
    }
}
