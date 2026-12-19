package aria.skip

import androidx.compose.animation.core.animate
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.changedToUp
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.disabled
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.traversalIndex
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.abs
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch

/** What the piano shows. `follows`: it moves to the selected note when that is out of view. */
internal class PianoState(val enabled: Boolean, val follows: Boolean, val flats: Boolean,
                          pitchClass: String, midi: String, chord: String) {
    val pitchClass = pitchClass.toIntOrNull()
    val midi = midi.toIntOrNull()
    val chord = chord.split(",").mapNotNull { it.toIntOrNull() }
}

/**
 * The note panel's piano, on phones and tablets: one drawing instead of a view per key. Its rules
 * are ScoreReaderWidePitchKeyboard's: `fewest` to `most` white keys, each about `keyWidth` dp.
 *
 * `words` are ScoreReaderNoteEntrySurface's kotlinPianoWords, for screen readers. One drawing has nothing for them to land
 * on, so while one runs an invisible, named button lies over each key; with TalkBack, buttons over
 * the piano also move it by an octave, and it no longer moves by itself.
 */
internal class AriaPiano(state: PianoState, private val fewest: Int, private val most: Int, private val keyWidth: Int,
                         sharpText: Float, private val words: List<String>, private val tap: (Int) -> Unit) {
    var state by mutableStateOf(state)
    private val blackKeyText = TextStyle(fontSize = sharpText.sp, fontWeight = FontWeight.Bold, color = Color.White)

    @Composable
    fun Keys(modifier: Modifier) {
        val keys = remember { Position() }
        val reader = rememberScreenReader()
        keys.stays = reader.talkBack
        Column(modifier, Arrangement.spacedBy(4.dp)) {
            if (reader.talkBack) OctaveButtons(keys)
            Box(Modifier.weight(1f).fillMaxWidth()) {
                Drawing(keys, Modifier.fillMaxSize())
                if (reader.running) KeyButtons(keys)
            }
        }
    }

    @Composable
    private fun Drawing(keys: Position, modifier: Modifier) {
        val measurer = rememberTextMeasurer()
        val scope = rememberCoroutineScope()
        Canvas(modifier.clipToBounds().pointerInput(Unit) {
            awaitEachGesture {
                val down = awaitFirstDown()
                if (!state.enabled) return@awaitEachGesture
                down.consume()
                keys.settle?.cancel()
                keys.translation = 0f
                val start = keys.offset
                val white = size.width / keys.count(size.width / density).toFloat()
                while (true) {
                    val change = awaitPointerEvent().changes.firstOrNull { it.id == down.id }
                    if (change == null) { keys.translation = 0f; break }
                    val moved = change.position.x - down.position.x
                    if (change.changedToUp()) {
                        change.consume()
                        if (abs(moved) > 14.dp.toPx()) {
                            keys.drag(moved, start, white)
                            val rest = keys.translation
                            keys.settle = scope.launch {
                                animate(rest, 0f, animationSpec = spring(0.86f, 503f)) { value, _ -> keys.translation = value }
                            }
                        } else {
                            keys.translation = 0f
                            keys.hit(change.position, white, size.height.toFloat(), density)?.let(tap)
                        }
                        break
                    }
                    if (change.isConsumed) { keys.translation = 0f; break }
                    if (abs(moved) > 3.dp.toPx()) { change.consume(); keys.drag(moved, start, white) } else keys.translation = 0f
                }
            }
        }.alpha(if (state.enabled) 1f else 0.55f)) {
            val s = state
            val count = keys.count(size.width / density)
            keys.follow(s, count)
            keys.tick
            val white = size.width / count
            val first = keys.first(count) - 1
            val origin = keys.translation - white
            val active = { pitch: Int ->
                if (s.chord.isNotEmpty()) pitch in s.chord else if (s.midi != null) s.midi == pitch else s.pitchClass == pitch % 12
            }
            // The keys don't grow with the text size, so their names grow only a little.
            val grow = minOf(fontScale, 1.2f) / fontScale
            val exact = { pitch: Int -> pitch in s.chord || s.midi == pitch }
            val name = { pitch: Int -> (if (s.flats) flatNames else sharpNames)[pitch % 12] + (pitch / 12 - 1) }
            for (i in 0..count + 1) {
                val pitch = keys.pitch(first + i)
                val x = origin + white * i
                val real = pitch in 21..108
                drawRect(if (real && active(pitch)) Color(0.88f, 0.93f, 1f) else Color.White, Offset(x, 0f), Size(white, size.height))
                drawRect(Color.Black.copy(alpha = 0.18f), Offset(x + white - 1.dp.toPx(), 0f), Size(1.dp.toPx(), size.height))
                if (real && (pitch % 12 == 0 || if (s.chord.isNotEmpty()) pitch in s.chord else s.midi == pitch)) {
                    val label = measurer.measure(if (exact(pitch)) name(pitch) else "C${pitch / 12 - 1}", keyText.copy(fontSize = keyText.fontSize * grow), softWrap = false, maxLines = 1)
                    drawText(label, topLeft = Offset(x + (white - label.size.width) / 2, size.height - 8.dp.toPx() - label.size.height))
                }
            }
            val width = minOf(white * 0.58f, 34.dp.toPx())
            val height = keys.blackHeight(size.height / density).dp.toPx()
            val corner = 4.dp.toPx()
            for (i in 0..count) {
                val pitch = keys.pitch(first + i) + 1
                if (pitch - 1 < 21 || keys.pitch(first + i + 1) != pitch + 1 || pitch + 1 > 108) continue
                val x = origin + white * (i + 1) - width / 2
                blackShadow.maskFilter = android.graphics.BlurMaskFilter(2.dp.toPx(), android.graphics.BlurMaskFilter.Blur.NORMAL)
                drawContext.canvas.nativeCanvas.drawRoundRect(x, 1.dp.toPx(), x + width, height + 1.dp.toPx(), corner, corner, blackShadow)
                drawRoundRect(if (active(pitch)) Color(0.12f, 0.34f, 0.78f) else Color(0.08f, 0.09f, 0.10f), Offset(x, 0f),
                    Size(width, height), CornerRadius(corner))
                if (active(pitch) && (s.midi != null || s.chord.isNotEmpty())) {
                    val label = measurer.measure(name(pitch), blackKeyText.copy(fontSize = blackKeyText.fontSize * grow), softWrap = false, maxLines = 1)
                    drawText(label, topLeft = Offset(x + (width - label.size.width) / 2, height - 5.dp.toPx() - label.size.height))
                }
            }
        }
    }

    /** An invisible button over each visible key, named "C4" or "F sharp 4" and read from low to high. */
    @Composable
    private fun KeyButtons(keys: Position) = BoxWithConstraints(Modifier.fillMaxSize().clipToBounds().semantics { isTraversalGroup = true }) {
        val s = state
        val count = keys.count(maxWidth.value)
        keys.follow(s, count)
        keys.tick
        val first = keys.first(count)
        val white = maxWidth / count
        val black = minOf(white * 0.58f, 34.dp)
        for (i in 0 until count) KeyButton(keys, s, keys.pitch(first + i), white * i, white, maxHeight)
        // Over the white ones, so touching a black key finds it.
        for (i in 0 until count - 1) {
            val low = keys.pitch(first + i)
            if (keys.pitch(first + i + 1) == low + 2) {
                KeyButton(keys, s, low + 1, white * (i + 1) - black / 2, black, keys.blackHeight(maxHeight.value).dp)
            }
        }
    }

    @Composable
    private fun KeyButton(keys: Position, s: PianoState, pitch: Int, x: Dp, width: Dp, height: Dp) {
        Box(Modifier.offset(x).size(width, height).semantics {
            contentDescription = spoken(pitch, s.flats)
            role = Role.Button
            traversalIndex = pitch.toFloat()
            // Only when it is: a button with `selected = false` is read as "not checked".
            if (if (s.chord.isNotEmpty()) pitch in s.chord else s.midi == pitch) selected = true
            if (s.enabled) onClick { tap(pitch); true } else disabled()
            customActions = listOf(CustomAccessibilityAction(words[0]) { move(keys, 1) }, CustomAccessibilityAction(words[1]) { move(keys, -1) })
        })
    }

    /** Dragging the piano sideways is a TalkBack swipe, so these move it instead. */
    @Composable
    private fun OctaveButtons(keys: Position) = BoxWithConstraints(Modifier.fillMaxWidth().height(24.dp)) {
        val count = keys.count(maxWidth.value)
        keys.follow(state, count)
        keys.tick
        Row(Modifier.fillMaxSize(), Arrangement.SpaceBetween, Alignment.CenterVertically) {
            OctaveButton(AriaIcons.left, words[1], keys.canMove(-1, count)) { move(keys, -1) }
            BasicText(range(keys, count), style = rangeText, maxLines = 1)
            OctaveButton(AriaIcons.right, words[0], keys.canMove(1, count)) { move(keys, 1) }
        }
    }

    @Composable
    private fun OctaveButton(icon: ImageVector, label: String, enabled: Boolean, tap: () -> Unit) {
        Box(Modifier.alpha(if (enabled) 1f else 0.35f).size(56.dp, 24.dp).clip(CircleShape).background(Color.Black.copy(alpha = 0.08f))
            .clickable(enabled, role = Role.Button, onClick = tap).semantics { contentDescription = label }, Alignment.Center) {
            Icon(icon, 13, Color.Black.copy(alpha = 0.72f))
        }
    }

    private fun move(keys: Position, octaves: Int): Boolean {
        keys.move(octaves)
        AriaAccessibility().announce(range(keys, keys.shown), false)
        return true
    }

    /** "F4 to F5" */
    private fun range(keys: Position, count: Int): String {
        val first = keys.first(count)
        return words[2].replace("{0}", spoken(keys.pitch(first), state.flats)).replace("{1}", spoken(keys.pitch(first + count - 1), state.flats))
    }

    /** "C4", "F sharp 4": the accidental as a word, as speech engines read ♯ and ♭ unevenly. */
    private fun spoken(pitch: Int, flats: Boolean): String {
        val name = (if (flats) flatNames else sharpNames)[pitch % 12]
        val octave = "${pitch / 12 - 1}"
        if (name.length == 1) return name + octave
        return words[if (flats) 4 else 3].replace("{0}", name.take(1)).replace("{1}", octave)
    }

    private inner class Position {
        private var locked: Int? = null
        var offset = 0
        var translation by mutableFloatStateOf(0f)
        var tick by mutableIntStateOf(0)
        var settle: Job? = null
        private var seen: Pair<Int?, Boolean>? = null
        var shown = fewest
            private set
        /** TalkBack is on: the piano moves only when asked, so no other key slides under its cursor. */
        var stays = false

        fun count(width: Float) = (width / keyWidth).toInt().coerceIn(fewest, most).also { shown = it }
        fun pitch(index: Int) = Math.floorDiv(index, 7) * 12 + naturals[Math.floorMod(index, 7)]
        private fun index(pitch: Int) = pitch / 12 * 7 + steps[pitch % 12]
        private fun clamp(index: Int, count: Int) = index.coerceIn(index(21), index(108) - count + 1)
        fun first(count: Int) = clamp(index(locked ?: 48) + offset, count)

        /** Moves to the selected note when it is out of view. */
        fun follow(s: PianoState, count: Int) {
            val now = s.midi to s.follows
            if (now == seen) return
            seen = now
            val midi = s.midi ?: return
            if (!s.follows || stays && (locked != null || offset != 0)) return
            if (locked == null || midi !in pitch(first(count))..pitch(first(count) + count - 1)) {
                locked = pitch(clamp(index(midi) - count / 2, count))
                offset = 0
            }
        }

        fun canMove(octaves: Int, count: Int) = first(count).let { clamp(it + octaves, count) != it }

        fun move(octaves: Int) {
            settle?.cancel()
            translation = 0f
            offset = clamp(first(shown) + octaves * 7, shown) - index(locked ?: 48)
            tick++
        }

        /** In dp: shorter under the octave buttons, where the keys are. */
        fun blackHeight(height: Float) = if (stays) minOf(62f, height * 0.62f) else 62f

        fun drag(moved: Float, start: Int, white: Float) {
            val keys = (moved / white).toInt()
            val base = index(locked ?: 48)
            val wanted = base + start - keys
            val target = clamp(wanted, shown)
            offset = target - base
            translation = if (wanted == target) moved - keys * white else 0f
            tick++
        }

        fun hit(at: Offset, white: Float, height: Float, density: Float): Int? {
            if (at.y < 0 || at.y > height) return null
            val x = at.x + white
            val first = first(shown) - 1
            if (x < 0 || x > white * (shown + 2)) return null
            if (at.y <= (blackHeight(height / density) + 10) * density) {
                val reach = maxOf(minOf(white * 0.58f, 34 * density), minOf(white * 0.72f, 44 * density)) / 2
                for (i in shown downTo 0) {
                    val low = pitch(first + i)
                    if (low >= 21 && low + 2 <= 108 && pitch(first + i + 1) == low + 2 && abs(x - white * (i + 1)) <= reach) return low + 1
                }
            }
            return pitch(first + (x / white).toInt().coerceIn(0, shown + 1)).takeIf { it in 21..108 }
        }
    }

    private companion object {
        val naturals = intArrayOf(0, 2, 4, 5, 7, 9, 11)
        val steps = intArrayOf(0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6)
        val sharpNames = listOf("C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B")
        val flatNames = listOf("C", "D♭", "D", "E♭", "E", "F", "G♭", "G", "A♭", "A", "B♭", "B")
        val rangeText = TextStyle(fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Color.Black.copy(alpha = 0.72f))
        val keyText = TextStyle(fontSize = 18.sp, fontWeight = FontWeight.Medium, color = Color.Black.copy(alpha = 0.78f))
        val blackShadow = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { color = 0x4D000000 }
    }
}
