package aria.skip

import android.graphics.BitmapFactory
import androidx.annotation.Keep
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animate
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.derivedStateOf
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
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.changedToUp
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.abs
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import skip.foundation.ProcessInfo
import skip.ui.ComposeContext
import skip.ui.ContentComposer

// The phone's Edit note panel (Note and Select) and the tool bar under it. Written in Compose because
// the translated SwiftUI ones were about 43% of the work of entering Edit. Swift decides what is
// selected and enabled and hands that over as one line (AndroidKotlinView.swift); taps go back as
// events. iOS, tablets, sideways phones, drum staves and the other tools use the Swift views
// (ScoreReaderNoteEntrySurface, ScoreReaderModeToolbar), so a change to the look goes in both.

private class PanelState(line: String) {
    private val fields = line.split("\t")
    private val bits = fields[0].toInt()
    private fun bit(index: Int) = bits shr index and 1 == 1
    val rhythm = bit(0); val dotted = bit(1); val editPitch = bit(2); val chordOn = bit(3)
    val chordEnabled = bit(4); val tied = bit(5); val note = bit(6); val rest = bit(7); val delete = bit(8)
    val beams = bit(9); val doubleAccidental = bit(10); val doubleDotted = bit(11)
    val undo = bit(12); val redo = bit(13); val navigate = bit(14); val keyboard = bit(15)
    val follows = bit(16); val flats = bit(17); val expanded = bit(18)
    val duration = fields[1].toInt()
    val accidental = fields[2]
    val voice = fields[3].toInt()
    val pitchClass = fields[4].toIntOrNull()
    val midi = fields[5].toIntOrNull()
    val chord = fields[6].split(",").mapNotNull { it.toIntOrNull() }
}

@Keep
class AriaNotePanel(labels: String, state: String, private val send: (String) -> String) : ContentComposer {
    private class Tool(val id: String, val glyph: String, val title: String, val scale: Float, val offset: Float,
                       val menu: List<Pair<String, String>>)

    private val lines = labels.split("\n").map { it.split("\t") }
    private val text = lines.first { it[0] == "S" }.drop(1)
    private val durations = lines.filter { it[0] == "D" }.map { Triple(it[1].toInt(), it[2], it[3]) }
    private val tuplets = lines.filter { it[0] == "T" }.map { it[1] to it[2] }
    private val tools = lines.filter { it[0] == "M" }.map { f ->
        Tool(f[1], f[2], f[3], f[4].toFloat(), f[5].toFloat(), f.drop(6).chunked(2).filter { it.size == 2 }.map { it[0] to it[1] })
    }
    private var state by mutableStateOf(PanelState(state))
    private val chordIcon: ImageBitmap? by lazy {
        runCatching {
            ProcessInfo.processInfo.androidContext.assets
                .open("aria/skip/Resources/Module.xcassets/ScoreReaderStackedChord.imageset/ScoreReaderStackedChord.png")
                .use { BitmapFactory.decodeStream(it).asImageBitmap() }
        }.getOrNull()
    }

    fun update(line: String) { state = PanelState(line) }

    @Composable
    override fun Compose(context: ComposeContext) = Panel(context.modifier)

    @Composable
    private fun Panel(modifier: Modifier) {
        val density = LocalDensity.current.density
        Column(modifier.fillMaxWidth().onSizeChanged { send("height\t${it.height / density}") }
            .then(panelShadow).background(panelFill, panelShape).border(0.8.dp, Color.White.copy(alpha = 0.38f), panelShape)) {
            Column(Modifier.padding(horizontal = 8.dp, vertical = 8.dp), Arrangement.spacedBy(4.dp)) {
                if (state.expanded) MoreTools()
                DurationRow()
                AccidentalRow()
            }
            Box(Modifier.padding(horizontal = 10.dp).fillMaxWidth().height(0.5.dp).background(Color.Black.copy(alpha = 0.06f)))
            Row(Modifier.padding(start = 6.dp, end = 6.dp, top = 6.dp, bottom = 8.dp), Arrangement.spacedBy(4.dp),
                Alignment.Bottom) {
                SideColumn(AriaIcons.undo, text[0], state.undo, "undo", AriaIcons.redo, text[1], state.redo, "redo")
                Keyboard(Modifier.weight(1f).height(86.dp))
                SideColumn(AriaIcons.right, text[2], state.navigate, "next", AriaIcons.left, text[3], state.navigate, "previous")
            }
        }
    }

    @Composable
    private fun DurationRow() {
        val s = state
        Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(4.dp)) {
            for ((value, glyph, title) in durations) {
                Cell(s.duration == value, s.rhythm, title, "duration\t$value") {
                    Glyph(glyph, music(25f), 0f, ink(s.duration == value))
                }
            }
            Cell(s.dotted, s.rhythm, text[if (s.dotted) 5 else 4], "dot") { Glyph("·", symbolText, 0f, ink(s.dotted)) }
            Cell(s.expanded, true, text[if (s.expanded) 7 else 6], "expand") {
                Icon(if (s.expanded) AriaIcons.down else AriaIcons.up, 19, ink(s.expanded))
            }
        }
    }

    @Composable
    private fun AccidentalRow() {
        val s = state
        Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(4.dp)) {
            for ((index, a) in accidentals.withIndex()) {
                Cell(s.accidental == a.first, s.editPitch, text[8 + index], "accidental\t${a.first}") {
                    Glyph(a.second, music(26f), a.third * 26, ink(s.accidental == a.first))
                }
            }
            Cell(s.chordOn, s.chordEnabled, text[if (s.chordOn) 12 else 11], "chord") {
                chordIcon?.let { Image(it, null, Modifier.size(25.dp), colorFilter = ColorFilter.tint(ink(s.chordOn))) }
            }
            Cell(s.tied, s.note, text[13], "tie") { Glyph("⌒", symbolText, 0f, ink(s.tied)) }
            Cell(s.rest, s.rhythm, text[if (s.rest) 15 else 14], "rest") {
                Glyph("𝄽", music(26f), -3f, ink(s.rest))
            }
            var menu by remember { mutableStateOf(false) }
            Cell(false, s.rhythm, text[16], null, { menu = true }) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Box(Modifier.height(16.dp), Alignment.Center) { Glyph("3", tupletText) }
                    Canvas(Modifier.size(21.dp, 6.dp)) {
                        val w = 1.dp.toPx(); val top = 1.dp.toPx(); val ink = ink(false)
                        drawRect(ink, Offset(0f, top), Size(w, 4 * w))
                        drawRect(ink, Offset(w, size.height / 2 - w / 2), Size(size.width - 2 * w, w))
                        drawRect(ink, Offset(size.width - w, top), Size(w, 4 * w))
                    }
                }
                Menu(menu, tuplets, { menu = false }) { send("tuplet\t$it") }
            }
            Cell(false, s.delete, text[17], "delete") { Icon(AriaIcons.trash, 19, ink(false)) }
        }
    }

    @Composable
    private fun MoreTools() {
        val s = state
        val scroll = rememberScrollState()
        var touched by remember { mutableStateOf(false) }
        val hint by remember {
            derivedStateOf {
                if (scroll.value > 0) touched = true
                !touched && scroll.maxValue in 1 until Int.MAX_VALUE
            }
        }
        Box(Modifier.fillMaxWidth().height(50.dp)) {
            Row(Modifier.horizontalScroll(scroll).background(Color.White.copy(alpha = 0.66f), cell)
                .border(0.6.dp, Color.Black.copy(alpha = 0.08f), cell).padding(horizontal = 2.dp), Arrangement.spacedBy(2.dp)) {
                ToolCell(false, s.rhythm, text[19].replace("{0}", "${s.voice + 1}"),
                    (0..3).map { "$it" to text[19].replace("{0}", "${it + 1}") }, { send("voice\t$it") }, {}, "${s.voice}") {
                    Box(Modifier.height(24.dp).width(28.dp), Alignment.Center) {
                        Glyph(text[18].replace("{0}", "${s.voice + 1}"), voiceText)
                        Icon(AriaIcons.down, 7, Color.Black.copy(alpha = 0.45f), Modifier.align(Alignment.CenterEnd).offset(x = 10.dp))
                    }
                    Fitted(text[20], toolTitle)
                }
                for (tool in tools) {
                    val on = when (tool.id) { "32" -> s.duration == 32; "64" -> s.duration == 64; "dd" -> s.doubleDotted; else -> false }
                    val enabled = when (tool.id) {
                        "32", "64", "dd" -> s.rhythm; "beam" -> s.beams; "bb", "x" -> s.doubleAccidental; else -> s.note
                    }
                    ToolCell(on, enabled, tool.title, tool.menu, { send("more\t${tool.id}\t$it") }, { send("more\t${tool.id}") }) {
                        Box(Modifier.height(24.dp), Alignment.Center) {
                            Glyph(tool.glyph, music(21f * tool.scale), tool.offset, if (on) Color.White else ink82)
                        }
                        Fitted(tool.title, if (on) toolTitleOn else toolTitle)
                    }
                }
            }
            if (hint) Row(Modifier.align(Alignment.CenterEnd).fillMaxHeight()) {
                Box(Modifier.width(20.dp).fillMaxHeight()
                    .background(Brush.horizontalGradient(listOf(Color.White.copy(alpha = 0f), Color.White.copy(alpha = 0.96f)))))
                Box(Modifier.width(24.dp).fillMaxHeight().background(Color.White.copy(alpha = 0.96f)), Alignment.Center) {
                    Icon(AriaIcons.right, 13, blue.copy(alpha = 0.72f))
                }
            }
        }
    }

    @Composable
    private fun ToolCell(on: Boolean, enabled: Boolean, label: String, menu: List<Pair<String, String>>,
                         choose: (String) -> Unit, tap: () -> Unit, current: String? = null, content: @Composable () -> Unit) {
        var open by remember { mutableStateOf(false) }
        Box {
            Column(Modifier.size(60.dp, 50.dp).alpha(if (enabled) 1f else 0.42f).clip(RoundedCornerShape(6.dp))
                .background(if (on) Color(0.12f, 0.45f, 0.95f) else Color.Transparent)
                .clickable(enabled, role = Role.Button) { if (menu.isEmpty()) tap() else open = true }
                .semantics { contentDescription = label },
                Arrangement.spacedBy(2.dp, Alignment.CenterVertically), Alignment.CenterHorizontally) { content() }
            if (menu.isNotEmpty()) Menu(open, menu, { open = false }, current, choose)
        }
    }

    @Composable
    private fun Menu(open: Boolean, items: List<Pair<String, String>>, close: () -> Unit, current: String? = null,
                     choose: (String) -> Unit) {
        if (open) DropdownMenu(true, close) {
            for ((key, title) in items) DropdownMenuItem({ Text(title) }, { close(); choose(key) },
                trailingIcon = if (key == current) ({ Icon(AriaIcons.check, 17, ink82) }) else null)
        }
    }

    @Composable
    private fun RowScope.Cell(on: Boolean, enabled: Boolean, label: String, event: String?, tap: (() -> Unit)? = null,
                              content: @Composable () -> Unit) {
        Box(Modifier.weight(1f).height(46.dp).alpha(if (enabled) 1f else 0.42f).clip(cell)
            .background(if (on) selectedFill else Color.White.copy(alpha = 0.58f))
            .border(0.7.dp, if (on) blue.copy(alpha = 0.24f) else Color.Black.copy(alpha = 0.08f), cell)
            .clickable(enabled, role = Role.Button) { if (event != null) send(event) else tap?.invoke() }
            .semantics { contentDescription = label; this.selected = on }, Alignment.Center) { content() }
    }

    @Composable
    private fun SideColumn(top: ImageVector, topLabel: String, topOn: Boolean, topEvent: String,
                           bottom: ImageVector, bottomLabel: String, bottomOn: Boolean, bottomEvent: String) {
        Box(Modifier.size(36.dp, 80.dp).background(Color.White.copy(alpha = 0.55f), cell)
            .border(0.5.dp, Color.Black.copy(alpha = 0.05f), cell), Alignment.Center) {
            Column(Modifier.wrapContentSize(unbounded = true), horizontalAlignment = Alignment.CenterHorizontally) {
                SideButton(top, topLabel, topOn, topEvent)
                Box(Modifier.size(24.dp, 1.dp).background(Color.Black.copy(alpha = 0.08f)))
                SideButton(bottom, bottomLabel, bottomOn, bottomEvent)
            }
        }
    }

    @Composable
    private fun SideButton(icon: ImageVector, label: String, enabled: Boolean, event: String) {
        Box(Modifier.requiredSize(38.dp, 42.dp).alpha(if (enabled) 1f else 0.35f).clickable(enabled, role = Role.Button) { send(event) }
            .semantics { contentDescription = label }, Alignment.Center) { Icon(icon, 17, Color.Black.copy(alpha = 0.78f)) }
    }

    // The piano: one drawing instead of a view per key. Its rules are ScoreReaderWidePitchKeyboard's.

    @Composable
    private fun Keyboard(modifier: Modifier) {
        val keys = remember { Keys() }
        val measurer = rememberTextMeasurer()
        val scope = rememberCoroutineScope()
        Canvas(modifier.clipToBounds().pointerInput(Unit) {
            awaitEachGesture {
                val down = awaitFirstDown()
                if (!state.keyboard) return@awaitEachGesture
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
                            keys.hit(change.position, white, size.height.toFloat(), density)?.let { send("key\t$it") }
                        }
                        break
                    }
                    if (change.isConsumed) { keys.translation = 0f; break }
                    if (abs(moved) > 3.dp.toPx()) { change.consume(); keys.drag(moved, start, white) } else keys.translation = 0f
                }
            }
        }.alpha(if (state.keyboard) 1f else 0.55f)) {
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
            val height = 62.dp.toPx()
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

    private class Keys {
        private var locked: Int? = null
        var offset = 0
        var translation by mutableFloatStateOf(0f)
        var tick by mutableIntStateOf(0)
        var settle: Job? = null
        private var seen: Pair<Int?, Boolean>? = null
        private var shown = 7

        fun count(width: Float) = (width / 42).toInt().coerceIn(7, 8).also { shown = it }
        fun pitch(index: Int) = Math.floorDiv(index, 7) * 12 + naturals[Math.floorMod(index, 7)]
        private fun index(pitch: Int) = pitch / 12 * 7 + steps[pitch % 12]
        private fun clamp(index: Int, count: Int) = index.coerceIn(index(21), index(108) - count + 1)
        fun first(count: Int) = clamp(index(locked ?: 48) + offset, count)

        /** Moves to the selected note when it is out of view. */
        fun follow(s: PanelState, count: Int) {
            val now = s.midi to s.follows
            if (now == seen) return
            seen = now
            val midi = s.midi ?: return
            if (!s.follows) return
            if (locked == null || midi !in pitch(first(count))..pitch(first(count) + count - 1)) {
                locked = pitch(clamp(index(midi) - count / 2, count))
                offset = 0
            }
        }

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
            if (at.y <= 72 * density) {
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
        val panelShape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp)
        val panelFill = Color.White.copy(alpha = 0.922f)
        val panelShadow = AriaShapeShadow(28.0, 28.0, 0.0, 0.0, 0.10, 20.0, 0.0, 8.0).shadow(Modifier)
        val naturals = intArrayOf(0, 2, 4, 5, 7, 9, 11)
        val steps = intArrayOf(0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6)
        val sharpNames = listOf("C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B")
        val flatNames = listOf("C", "D♭", "D", "E♭", "E", "F", "G♭", "G", "A♭", "A", "B♭", "B")
        /** How far down each moves, in ems, to centre it (AndroidAccidentalGlyph). */
        val accidentals = listOf(Triple("sharp", "♯", 0.055f), Triple("flat", "♭", 0.15f), Triple("natural", "♮", 0.05f))
        val keyText = TextStyle(fontSize = 18.sp, fontWeight = FontWeight.Medium, color = Color.Black.copy(alpha = 0.78f))
        val blackKeyText = TextStyle(fontSize = 7.sp, fontWeight = FontWeight.Bold, color = Color.White)
        val symbolText = TextStyle(fontSize = 23.sp, fontWeight = FontWeight.SemiBold)
        val tupletText = TextStyle(fontSize = 16.sp, fontWeight = FontWeight.SemiBold, fontStyle = FontStyle.Italic)
        val voiceText = TextStyle(fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
        val toolTitle = TextStyle(fontSize = 8.sp, fontWeight = FontWeight.Medium, color = ink82)
        val toolTitleOn = toolTitle.copy(color = Color.White)
        val blackShadow = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { color = 0x4D000000 }
        private val musicFont = FontFamily(Font(R.font.bravuratext))
        private val musicStyles = HashMap<Float, TextStyle>()
        fun music(size: Float) = musicStyles.getOrPut(size) { TextStyle(fontSize = size.sp, fontFamily = musicFont) }
    }
}

/** The phone's tool bar under the panel (ScoreReaderModeToolbar, compact). */
@Keep
class AriaModeBar(labels: String, state: String, private val send: (String) -> String) : ContentComposer {
    private val titles = labels.split("\t")
    private var state by mutableStateOf(state)

    fun update(line: String) { state = line }

    @Composable
    override fun Compose(context: ComposeContext) = Bar(context.modifier)

    @Composable
    private fun Bar(modifier: Modifier) {
        // category, then one 1 or 0 per button: whether it can be tapped.
        val (active, enabled) = state.split("\t")
        val inset = WindowInsets.navigationBars.getBottom(LocalDensity.current)
        Row(modifier.fillMaxWidth().drawBehind {
            drawRect(Color.White.copy(alpha = 0.922f), size = Size(size.width, size.height + inset))
            drawRect(Color.Black.copy(alpha = 0.08f), size = Size(size.width, 0.5.dp.toPx()))
        }.padding(start = 4.dp, end = 4.dp, top = 4.dp, bottom = 2.dp)) {
            for ((index, item) in items.withIndex()) {
                val on = item.first == active
                Tab(titles[index], item.second, item.first == "notes", on, enabled[index] == '1') { send("mode\t${item.first}") }
            }
        }
    }

    @Composable
    private fun RowScope.Tab(title: String, icon: ImageVector?, plus: Boolean, on: Boolean, enabled: Boolean, tap: () -> Unit) {
        val color = if (on) accent else ink82
        Column(Modifier.weight(1f).height(62.dp).alpha(if (enabled) 1f else 0.42f).clip(cell)
            .then(if (on) Modifier.background(Color(0.88f, 0.94f, 1f)).border(0.75.dp, blue.copy(alpha = 0.28f), cell) else Modifier)
            .clickable(enabled, role = Role.Tab, onClick = tap).semantics { this.selected = on },
            Arrangement.spacedBy(3.dp, Alignment.CenterVertically), Alignment.CenterHorizontally) {
            Box(Modifier.size(24.dp), Alignment.Center) {
                if (icon != null) Icon(icon, 18, color)
                else Glyph("f", expressionText, 0f, color, Modifier.clearAndSetSemantics {}.rotate(-3f))
                if (plus) Box(Modifier.align(Alignment.BottomEnd).offset(4.dp, 2.dp).background(Color.White, CircleShape)) {
                    Icon(AriaIcons.plusCircle, 9, color)
                }
            }
            Fitted(title, if (on) titleOn else titleOff)
        }
    }

    private companion object {
        val items = listOf("notes" to AriaIcons.note, "select" to AriaIcons.cursor, "text" to AriaIcons.textSize,
            "repeats" to AriaIcons.repeat, "expression" to null, "layout" to AriaIcons.grid, "more" to AriaIcons.dots)
        val titleOn = TextStyle(fontSize = 9.sp, fontWeight = FontWeight.SemiBold, color = accent)
        val titleOff = TextStyle(fontSize = 9.sp, fontWeight = FontWeight.Medium, color = ink82)
        val expressionText = TextStyle(fontSize = 23.sp, fontWeight = FontWeight.Bold, fontFamily = FontFamily.Serif, fontStyle = FontStyle.Italic)
    }
}

private val accent = Color(0f, 0.48f, 1f)
private val blue = Color(0xFF007AFF)
private val selectedFill = Color(0.86f, 0.93f, 1f)
private val ink82 = Color.Black.copy(alpha = 0.82f)
private val cell = RoundedCornerShape(10.dp)
private fun ink(on: Boolean) = if (on) accent else Color.Black.copy(alpha = 0.84f)

@Composable
private fun Glyph(text: String, style: TextStyle, down: Float = 0f, color: Color = ink(false), modifier: Modifier = Modifier) {
    Text(text, modifier.wrapContentSize(unbounded = true).offset(y = down.dp), color, style = style, softWrap = false, maxLines = 1)
}

/** One line, shrunk to fit: long names in some languages, and large text, don't fit a cell. */
@Composable
internal fun Fitted(text: String, style: TextStyle) {
    Text(text, Modifier.layout { measurable, constraints ->
        val placeable = measurable.measure(Constraints())
        val scale = (constraints.maxWidth / placeable.width.toFloat()).coerceAtMost(1f)
        val width = minOf(placeable.width, constraints.maxWidth)
        layout(width, placeable.height) {
            placeable.placeWithLayer((width - placeable.width) / 2, 0) { scaleX = scale; scaleY = scale }
        }
    }, style = style, softWrap = false, maxLines = 1)
}
