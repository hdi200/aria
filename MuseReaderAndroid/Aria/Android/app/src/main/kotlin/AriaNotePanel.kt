package aria.skip

import android.graphics.BitmapFactory
import androidx.annotation.Keep
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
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
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import skip.foundation.ProcessInfo
import skip.ui.ComposeContext
import skip.ui.ContentComposer

// The phone's Edit note panel (Note and Select) and the tool bar under it. Written in Compose because
// the translated SwiftUI ones were about 43% of the work of entering Edit. Swift decides what is
// selected and enabled and hands that over as one line (AndroidKotlinView.swift); taps go back as
// events. Tablets have their own layout in AriaTabletPanel.kt. iOS, sideways phones, drum staves and the
// other tools use the Swift views (ScoreReaderNoteEntrySurface, ScoreReaderModeToolbar), so a change to
// the look goes in both.

private class PanelState(line: String) {
    private val fields = line.split("\t")
    private val bits = fields[0].toInt()
    private fun bit(index: Int) = bits shr index and 1 == 1
    val rhythm = bit(0); val dotted = bit(1); val editPitch = bit(2); val chordOn = bit(3)
    val chordEnabled = bit(4); val tied = bit(5); val note = bit(6); val rest = bit(7); val delete = bit(8)
    val beams = bit(9); val doubleAccidental = bit(10); val doubleDotted = bit(11)
    val undo = bit(12); val redo = bit(13); val navigate = bit(14)
    val expanded = bit(18)
    val duration = fields[1].toInt()
    val accidental = fields[2]
    val voice = fields[3].toInt()
    val piano = PianoState(bit(15), bit(16), bit(17), fields[4], fields[5], fields[6])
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
    private val piano = AriaPiano(this.state.piano, 7, 8, 42, 7f, lines.first { it[0] == "P" }.drop(1)) { send("key\t$it") }

    fun update(line: String) { state = PanelState(line); piano.state = state.piano }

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
                piano.Keys(Modifier.weight(1f).height(86.dp))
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

    private companion object {
        val panelShape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp)
        val panelFill = Color.White.copy(alpha = 0.922f)
        val panelShadow = AriaShapeShadow(28.0, 28.0, 0.0, 0.0, 0.10, 20.0, 0.0, 8.0).shadow(Modifier)
        val symbolText = TextStyle(fontSize = 23.sp, fontWeight = FontWeight.SemiBold)
        val tupletText = TextStyle(fontSize = 16.sp, fontWeight = FontWeight.SemiBold, fontStyle = FontStyle.Italic)
        val voiceText = TextStyle(fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
        val toolTitle = TextStyle(fontSize = 8.sp, fontWeight = FontWeight.Medium, color = ink82)
        val toolTitleOn = toolTitle.copy(color = Color.White)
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
            .clickable(enabled, role = Role.Tab, onClick = tap).quietlySelected(on),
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
internal val blue = Color(0xFF007AFF)
private val selectedFill = Color(0.86f, 0.93f, 1f)
internal val ink82 = Color.Black.copy(alpha = 0.82f)
private val cell = RoundedCornerShape(10.dp)
private fun ink(on: Boolean) = if (on) accent else Color.Black.copy(alpha = 0.84f)

internal val chordIcon: ImageBitmap? by lazy {
    runCatching {
        ProcessInfo.processInfo.androidContext.assets
            .open("aria/skip/Resources/Module.xcassets/ScoreReaderStackedChord.imageset/ScoreReaderStackedChord.png")
            .use { BitmapFactory.decodeStream(it).asImageBitmap() }
    }.getOrNull()
}

private val musicFont = FontFamily(Font(R.font.bravuratext))
private val musicStyles = HashMap<Float, TextStyle>()
internal fun music(size: Float) = musicStyles.getOrPut(size) { TextStyle(fontSize = size.sp, fontFamily = musicFont) }

/** Each kind, its sign, and how far down it moves, in ems, to centre it (AndroidAccidentalGlyph). */
internal val accidentals = listOf(Triple("sharp", "♯", 0.055f), Triple("flat", "♭", 0.15f), Triple("natural", "♮", 0.05f))

@Composable
internal fun Glyph(text: String, style: TextStyle, down: Float = 0f, color: Color = ink(false), modifier: Modifier = Modifier) {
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

@Composable
internal fun Menu(open: Boolean, items: List<Pair<String, String>>, close: () -> Unit, current: String? = null,
                 choose: (String) -> Unit) {
    if (open) DropdownMenu(true, close) {
        for ((key, title) in items) DropdownMenuItem({ Text(title) }, { close(); choose(key) },
            trailingIcon = if (key == current) ({ Icon(AriaIcons.check, 17, ink82) }) else null)
    }
}
