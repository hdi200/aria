// ARIA PATCH: how a container learns that its content wants to expand, and tells the ones around it.
package skip.ui

import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.runtime.Composable
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.Modifier

/**
 * Used by `ComposeFlexibleContainer`, one per container and remembered for its lifetime.
 *
 * Skip did this with closures created on every composition, which cost two kinds of rebuild:
 *
 * - The closures reach the content through the environment, so new ones told everything inside that
 *   something had changed, whenever the container recomposed. [flexibleWidth] and [flexibleHeight]
 *   are created once instead.
 * - A container learns from a side effect that its content wants to expand, and recomposes. Only then
 *   did its own modifier tell the container around it, which recomposed a frame later, and so on.
 *   Each container now passes the value on right away, so they all recompose together.
 *
 * The values containers settle on are the same as before.
 */
internal class AriaFlexibleExpansion(
    private val contentWidthMax: MutableState<Float?>,
    private val contentHeightMax: MutableState<Float?>
) {
    var parent: AriaFlexibleExpansion? = null

    /** Whether the container's own modifier asks for what its content does. */
    var passesWidth = false
    var passesHeight = false

    /** In a scroll direction an expanding container sizes itself instead of asking for space. */
    var scrollsWidth = false
    var scrollsHeight = false

    /** The remembered values again, to check without making the content depend on them. */
    private var knownWidth = contentWidthMax.value
    private var knownHeight = contentHeightMax.value

    val flexibleWidth: @Composable (Float?, Float?, Float?) -> Modifier = { ideal, min, max ->
        if (max != null && needsUpdate(knownWidth, max)) {
            SideEffect { expandWidth(max) }
        }
        EnvironmentValues.shared._flexibleWidthModifier?.invoke(ideal, min, max)
            ?: (if (max?.isFlexibleExpanding == true) Modifier.fillMaxWidth() else Modifier)
                .applyNonExpandingFlexibleWidth(ideal = ideal, min = min, max = max)
    }

    val flexibleHeight: @Composable (Float?, Float?, Float?) -> Modifier = { ideal, min, max ->
        if (max != null && needsUpdate(knownHeight, max)) {
            SideEffect { expandHeight(max) }
        }
        EnvironmentValues.shared._flexibleHeightModifier?.invoke(ideal, min, max)
            ?: (if (max?.isFlexibleExpanding == true) Modifier.fillMaxHeight() else Modifier)
                .applyNonExpandingFlexibleHeight(ideal = ideal, min = min, max = max)
    }

    private fun expandWidth(max: Float) {
        if (!needsUpdate(knownWidth, max)) return
        val merged = contentMax(max)
        knownWidth = merged
        contentWidthMax.value = merged
        if (passesWidth && !(scrollsWidth && merged.isFlexibleExpanding)) parent?.expandWidth(merged)
    }

    private fun expandHeight(max: Float) {
        if (!needsUpdate(knownHeight, max)) return
        val merged = contentMax(max)
        knownHeight = merged
        contentHeightMax.value = merged
        if (passesHeight && !(scrollsHeight && merged.isFlexibleExpanding)) parent?.expandHeight(merged)
    }

    /** What a container remembers when its content asks for [max]. */
    private fun contentMax(max: Float): Float = when {
        max == Float.flexibleFill -> Float.flexibleFill
        max.isFlexibleExpanding -> Float.flexibleUnknownWithSpace
        else -> Float.flexibleUnknownNonExpanding
    }

    /** A container only moves up: nothing, then non-expanding, then expanding, then fill. */
    private fun needsUpdate(current: Float?, max: Float): Boolean = when {
        current == Float.flexibleFill -> false
        max == Float.flexibleFill -> true
        max.isFlexibleExpanding -> current != Float.flexibleSpace && current != Float.flexibleUnknownWithSpace
        else -> current == null
    }
}
