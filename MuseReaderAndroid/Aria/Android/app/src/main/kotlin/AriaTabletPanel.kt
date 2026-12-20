package aria.skip

import androidx.annotation.Keep
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.windowInsetsBottomHeight
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import skip.ui.ComposeContext
import skip.ui.ContentComposer

// The tablet's Edit panel in pieces: the row of modes on top, the note tools (Note and Select), the
// piano with its pitch arrows, and the strip of note tools beside the page. Each is its own view, so
// an edit redraws only the pieces it changed. The other tools' rows and the drum pad between them
// are Swift views (ScoreReaderNoteEntrySurface.regularBody), as is everything on iOS, so a change
// to the look goes in both. Swift describes what to show in one line (AndroidKotlinView.swift).

private fun bit(line: String, index: Int) = line.toInt() shr index and 1 == 1

/** Undo and redo, the voice (Note Entry and Select), the modes, previous and next, delete. */
@Keep
class AriaTabletTop(labels: String, state: String, private val send: (String) -> String) : ContentComposer {
    private val text = labels.split("\t").map { it.replace('\u001F', '\n') }
    private var state by mutableStateOf(state.split("\t"))

    fun update(line: String) { state = line.split("\t") }

    @Composable
    override fun Compose(context: ComposeContext) {
        val (flags, voice, active, enabled) = state
        // Note Entry picks the voice to enter in; Select moves the selected note to another voice.
        val showsVoice = active == "notes" || active == "select"
        // Under 1000 dp the buttons sit closer and the modes take what is left between them.
        val tight = LocalConfiguration.current.screenWidthDp < 1000
        val left: @Composable () -> Unit = {
            if (showsVoice) Voice(voice.toInt(), bit(flags, 4))
            Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                Tap(AriaIcons.undo, text[0], bit(flags, 0), "undo")
                Tap(AriaIcons.redo, text[1], bit(flags, 1), "redo")
            }
        }
        val right: @Composable () -> Unit = {
            Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                Tap(AriaIcons.left, text[2], bit(flags, 2), "previous")
                Tap(AriaIcons.right, text[3], bit(flags, 2), "next")
            }
            Tap(AriaIcons.trash, text[4], bit(flags, 3), "delete")
        }
        if (tight) {
            Row(context.modifier.fillMaxWidth().padding(horizontal = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) { left() }
                Box(Modifier.weight(1f).padding(horizontal = 6.dp), Alignment.Center) { Modes(active, enabled, true) }
                Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) { right() }
            }
        } else {
            val side = if (showsVoice) 152.dp else 126.dp
            Row(context.modifier.fillMaxWidth().padding(horizontal = 24.dp),
                Arrangement.spacedBy(10.dp, Alignment.CenterHorizontally), Alignment.CenterVertically) {
                Row(Modifier.width(side), Arrangement.spacedBy(8.dp, Alignment.End), Alignment.CenterVertically) { left() }
                Box(Modifier.weight(1f, fill = false)) { Modes(active, enabled, false) }
                Row(Modifier.width(side), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) { right() }
            }
        }
    }

    @Composable
    private fun Tap(icon: ImageVector, label: String, enabled: Boolean, event: String) {
        Box(Modifier.size(34.dp).alpha(if (enabled) 1f else 0.38f).clickable(enabled, role = Role.Button) { send(event) }
            .semantics { contentDescription = label }, Alignment.Center) { Icon(icon, 17, if (enabled) icon78 else Color.Black.copy(alpha = 0.088f)) }
    }

    @Composable
    private fun Voice(voice: Int, enabled: Boolean) {
        var open by remember { mutableStateOf(false) }
        val name = { index: Int -> text[5].replace("{0}", "${index + 1}") }
        Box(Modifier.size(34.dp).alpha(if (enabled) 1f else 0.42f).clip(chip)
            .background(if (voice == 0) Color.White.copy(alpha = 0.84f) else voiceColors[voice - 1])
            .border(0.75.dp, if (voice == 0) Color.Black.copy(alpha = 0.18f) else Color.White.copy(alpha = 0.35f), chip)
            .clickable(enabled, role = Role.Button) { open = true }.semantics { contentDescription = name(voice) }, Alignment.Center) {
            Glyph("${voice + 1}", voiceText, 0f, if (voice == 0) ink82 else Color.White, Modifier.clearAndSetSemantics {})
            Menu(open, (0..3).filter { it != voice }.map { "$it" to name(it) }, { open = false }) { send("voice\t$it") }
        }
    }

    @Composable
    private fun Modes(active: String, enabled: String, tight: Boolean) {
        Row(Modifier.fitWidth().then(barShadow).background(Color.White.copy(alpha = 0.72f), bar)
            .border(0.7.dp, Color.Black.copy(alpha = 0.06f), bar).padding(horizontal = if (tight) 4.dp else 10.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically) {
            for ((index, item) in modes.withIndex()) {
                if (index == 2) Box(Modifier.padding(horizontal = if (tight) 3.dp else 6.dp).size(1.dp, 34.dp).background(divider))
                Mode(text[6 + index], item.second, item.first == "notes", item.first == active, enabled[index] == '1', tight) {
                    send("mode\t${item.first}")
                }
            }
        }
    }

    @Composable
    private fun Mode(title: String, icon: ImageVector?, plus: Boolean, on: Boolean, enabled: Boolean, tight: Boolean, tap: () -> Unit) {
        val color = if (on) modeBlue else ink78
        Row(Modifier.height(34.dp).alpha(if (enabled) 1f else 0.42f).clip(mode)
            .then(if (on) Modifier.background(Color(0.88f, 0.94f, 1f)).border(0.8.dp, blue.copy(alpha = 0.28f), mode) else Modifier)
            .clickable(enabled, role = Role.Tab, onClick = tap).quietlySelected(on).padding(horizontal = if (tight) 6.dp else 11.dp),
            Arrangement.spacedBy(if (tight) 4.dp else 7.dp), Alignment.CenterVertically) {
            Box(Modifier.size(22.dp), Alignment.Center) {
                if (icon != null) Icon(icon, 17, if (on) color else icon78)
                else Glyph("f", expressionText, 1f, color, Modifier.clearAndSetSemantics {}.rotate(-3f))
                if (plus) Box(Modifier.align(Alignment.BottomEnd).offset(5.dp, 4.dp).background(Color.White, CircleShape)) {
                    Icon(AriaIcons.plusCircle, 9, color)
                }
            }
            Text(title, color = color, style = if (tight) modeTextTight else modeText, softWrap = false)
        }
    }

    private companion object {
        val modes = listOf("notes" to AriaIcons.musicList, "select" to AriaIcons.cursor, "repeats" to AriaIcons.repeat,
            "text" to AriaIcons.textSize, "expression" to null, "layout" to AriaIcons.grid, "more" to AriaIcons.dots)
        val ink78 = Color.Black.copy(alpha = 0.78f)
        /** Skip applies a symbol's opacity twice, so the same grey is lighter on symbols than on text. */
        val icon78 = Color.Black.copy(alpha = 0.61f)
        val modeBlue = Color(0.08f, 0.42f, 0.92f)
        val divider = Color(236, 235, 245)
        val bar = RoundedCornerShape(12.dp)
        val barShadow = AriaShapeShadow(12.0, 12.0, 12.0, 12.0, 0.10, 12.0, 0.0, 4.0).shadow(Modifier)
        val mode = RoundedCornerShape(9.dp)
        val chip = RoundedCornerShape(7.dp)
        val voiceColors = listOf(Color(0f, 0.50f, 0f), Color(0.77f, 0.25f, 0f), Color(0.76f, 0.10f, 0.54f))
        val voiceText = TextStyle(fontSize = 15.sp, fontWeight = FontWeight.Bold)
        val modeText = TextStyle(fontSize = 12.sp, fontWeight = FontWeight.Medium)
        val modeTextTight = modeText.copy(fontSize = 11.sp)
        val expressionText = TextStyle(fontSize = 19.sp, fontWeight = FontWeight.Bold, fontFamily = FontFamily.Serif, fontStyle = FontStyle.Italic)
    }
}

/** Shrunk evenly to the space it gets when it is wider: long names in some languages, and large text. */
private fun Modifier.fitWidth() = layout { measurable, constraints ->
    val placeable = measurable.measure(Constraints())
    val scale = (constraints.maxWidth / placeable.width.toFloat()).coerceAtMost(1f)
    val width = minOf(placeable.width, constraints.maxWidth)
    layout(width, placeable.height) {
        if (scale == 1f) placeable.place(0, 0)
        else placeable.placeWithLayer((width - placeable.width) / 2, 0) { scaleX = scale; scaleY = scale }
    }
}

/** What the note tools show, in the row over the piano and in the strip beside the page. */
private class NoteTools(line: String) {
    private val fields = line.split("\t")
    private fun on(index: Int) = bit(fields[0], index)
    val rhythm = on(0); val dotted = on(1); val pitch = on(2); val chordOn = on(3); val chordEnabled = on(4)
    val tied = on(5); val note = on(6); val rest = on(7); val beams = on(9); val doubleAccidental = on(10)
    val doubleDotted = on(11); val expanded = on(12)
    val duration = fields[1].toInt()
    val accidental = fields[2]
}

private class NoteToolLabels(labels: String) {
    class More(val id: String, val glyph: String, val title: String, val size: Float, val offset: Float, val menu: List<Pair<String, String>>)

    private val lines = labels.split("\n").map { it.split("\t") }
    val text = lines.first { it[0] == "S" }.drop(1)
    val durations = lines.filter { it[0] == "D" }.map { Triple(it[1].toInt(), it[2], it[3]) }
    val tuplets = lines.filter { it[0] == "T" }.map { it[1] to it[2] }
    val more = lines.filter { it[0] == "M" }.map { f ->
        More(f[1], f[2], f[3], f[4].toFloat(), f[5].toFloat(), f.drop(6).chunked(2).filter { it.size == 2 }.map { it[0] to it[1] })
    }
}

/** Note and Select's tools over the piano, with the More Notes row above them when it is open. */
@Keep
class AriaTabletTools(labels: String, state: String, private val send: (String) -> String) : ContentComposer {
    private val labels = NoteToolLabels(labels)
    private var state by mutableStateOf(NoteTools(state))

    fun update(line: String) { state = NoteTools(line) }

    @Composable
    override fun Compose(context: ComposeContext) {
        Column(context.modifier.fillMaxWidth().padding(horizontal = 52.dp), Arrangement.spacedBy(6.dp)) {
            if (state.expanded) Card { MoreTools() }
            Card { MainTools() }
        }
    }

    /** 14 equal columns in a card. One that doesn't fit at its narrowest is drawn smaller, so nothing is cut off. */
    @Composable
    private fun Card(content: @Composable RowScope.() -> Unit) {
        Row(Modifier.fillMaxWidth().layout { measurable, constraints ->
            val space = constraints.maxWidth
            val narrowest = 813.dp.roundToPx()
            val width = if (space >= narrowest) minOf(920.dp.roundToPx(), space) else narrowest
            val placeable = measurable.measure(Constraints.fixed(width, 72.dp.roundToPx()))
            val scale = minOf(1f, space / width.toFloat())
            layout(space, placeable.height) {
                if (scale == 1f) placeable.place((space - width) / 2, 0)
                else placeable.placeWithLayer((space - width) / 2, 0) { scaleX = scale; scaleY = scale }
            }
        }.background(Color.White.copy(alpha = 0.86f), card).border(0.7.dp, Color.Black.copy(alpha = 0.09f), card)
            .padding(horizontal = 10.dp), verticalAlignment = Alignment.CenterVertically, content = content)
    }

    @Composable
    private fun RowScope.MainTools() {
        val s = state
        Slot {
            Tool(null, s.chordOn, s.chordEnabled, labels.text[9], { send("chord") }) { color ->
                chordIcon?.let { Image(it, null, Modifier.size(27.dp), colorFilter = ColorFilter.tint(color)) }
            }
        }
        NoteToolButtons(s, labels, 52.dp, send) { _, button -> Divider(); Slot(button) }
        Divider()
        Slot {
            Tool(null, false, true, labels.text[if (s.expanded) 8 else 7], { send("expand") }) {
                Icon(if (s.expanded) AriaIcons.down else AriaIcons.up, 19, Color.Black.copy(alpha = 0.67f))
            }
        }
    }

    @Composable
    private fun RowScope.MoreTools() {
        val s = state
        for ((index, tool) in labels.more.withIndex()) {
            val on = when (tool.id) { "32" -> s.duration == 32; "64" -> s.duration == 64; "dd" -> s.doubleDotted; else -> false }
            val enabled = when (tool.id) {
                "32", "64", "dd" -> s.rhythm; "beam" -> s.beams; "bb", "x" -> s.doubleAccidental; else -> s.note
            }
            Slot {
                Tool(tool.title, on, enabled, tool.title, { send("more\t${tool.id}") }, 52.dp, tool.menu, { send("more\t${tool.id}\t$it") }) {
                    Glyph(tool.glyph, music(tool.size), tool.offset, it)
                }
            }
            if (index < labels.more.size - 1) Divider() else Spacer(Modifier.width(5.dp))
        }
        Spacer(Modifier.weight(1f)) // Over the arrow, so the two rows' columns line up.
    }

    @Composable
    private fun RowScope.Slot(content: @Composable () -> Unit) = Box(Modifier.weight(1f), Alignment.Center) { content() }

    @Composable
    private fun Divider() = Box(Modifier.padding(horizontal = 2.dp).size(1.dp, 38.dp).background(Color.Black.copy(alpha = 0.08f)))

    private companion object {
        val card = RoundedCornerShape(8.dp)
    }
}

/** The strip of note tools beside the page; Swift draws its card and the arrow that moves it. */
@Keep
class AriaNoteStrip(labels: String, state: String, private val send: (String) -> String) : ContentComposer {
    private val labels = NoteToolLabels(labels)
    private var state by mutableStateOf(NoteTools(state))

    fun update(line: String) { state = NoteTools(line) }

    @Composable
    override fun Compose(context: ComposeContext) {
        Column(context.modifier.width(52.dp), Arrangement.spacedBy(5.dp), Alignment.CenterHorizontally) {
            NoteToolButtons(state, labels, 52.dp, send) { startsGroup, button ->
                if (startsGroup) Box(Modifier.padding(vertical = 3.dp).size(36.dp, 0.5.dp).background(Color.Black.copy(alpha = 0.14f)))
                button()
            }
        }
    }
}

/** Whole to sixteenth, Dot, Rest, Tie, Tuplet and the accidentals; `place` puts each where it goes. */
@Composable
private fun NoteToolButtons(s: NoteTools, labels: NoteToolLabels, width: Dp, send: (String) -> String,
                            place: @Composable (startsGroup: Boolean, button: @Composable () -> Unit) -> Unit) {
    val text = labels.text
    for ((value, glyph, title) in labels.durations) place(false) {
        Tool(null, s.duration == value, s.rhythm, title, { send("duration\t$value") }) { Glyph(glyph, music(25f), 0f, it) }
    }
    place(true) { Tool(text[0], s.dotted, s.rhythm, text[0], { send("dot") }, width) { Glyph("𝅘𝅥.", music(21f), 0f, it) } }
    place(true) { Tool(text[1], s.rest, s.rhythm, text[1], { send("rest") }, width) { Glyph("𝄽", music(25f), 0f, it) } }
    place(true) { Tool(text[2], s.tied, s.note, text[2], { send("tie") }, width) { Glyph("⌒", tieText, 0f, it) } }
    place(true) {
        Tool(text[3], false, s.rhythm, text[3], {}, width, labels.tuplets, { send("tuplet\t$it") }) { Glyph("3", tupletText, 0f, it) }
    }
    for ((index, kind) in listOf(1, 2, 0).withIndex()) place(index == 0) {
        val (id, glyph, down) = accidentals[kind]
        Tool(text[4 + index], s.accidental == id, s.pitch, text[4 + index], { send("accidental\t$id") }, width) {
            Glyph(glyph, music(24f), down * 24, it)
        }
    }
}

/** ScoreReaderPaletteButton: a sign, with its name under it when it has one. With a menu, a tap opens that. */
@Composable
private fun Tool(title: String?, on: Boolean, enabled: Boolean, label: String, tap: () -> Unit, width: Dp = 38.dp,
                 menu: List<Pair<String, String>> = emptyList(), choose: (String) -> Unit = {}, glyph: @Composable (Color) -> Unit) {
    var open by remember { mutableStateOf(false) }
    val ink = if (on) Color.White else ink82
    Box(Modifier.size(width, if (title == null) 32.dp else 48.dp).alpha(if (enabled) 1f else 0.42f), Alignment.Center) {
        Box(Modifier.fillMaxSize().clip(tool).background(if (on) toolBlue else Color.Transparent)
            .clickable(enabled, role = Role.Button) { if (menu.isEmpty()) tap() else open = true }
            .semantics { contentDescription = label; selected = on })
        Column(Modifier.clearAndSetSemantics {}, Arrangement.spacedBy(2.dp), Alignment.CenterHorizontally) {
            Box(Modifier.height(if (title == null) 28.dp else 22.dp), Alignment.Center) { glyph(ink) }
            if (title != null) ToolTitle(title, if (on) toolTitleOn else toolTitle)
        }
        Menu(open, menu, { open = false }, choose = choose)
    }
}

/** One line, or two where the name has a place to break (String.toolLabelLineLimit). */
@Composable
private fun ToolTitle(title: String, style: TextStyle) {
    if (title.none { it.isWhitespace() || it == '­' || it in '぀'..'ヿ' || it in '一'..'鿿' }) return Fitted(title, style)
    Text(title, Modifier.fillMaxWidth(), style = style, textAlign = TextAlign.Center, maxLines = 2,
        autoSize = TextAutoSize.StepBased(style.fontSize * 0.72f, style.fontSize))
}

private val tool = RoundedCornerShape(6.dp)
private val toolBlue = Color(0.12f, 0.45f, 0.95f)
private val toolTitle = TextStyle(fontSize = 9.sp, fontWeight = FontWeight.Medium, color = ink82)
private val toolTitleOn = toolTitle.copy(color = Color.White)
private val tieText = TextStyle(fontSize = 21.sp, fontWeight = FontWeight.Medium)
private val tupletText = TextStyle(fontSize = 20.sp, fontWeight = FontWeight.SemiBold)

/** The piano between the half step and octave arrows. */
@Keep
class AriaTabletKeys(labels: String, state: String, private val send: (String) -> String) : ContentComposer {
    private val titles = labels.split("\t")
    private var nudges by mutableStateOf(bit(state.substringBefore('\t'), 3))
    private val piano = AriaPiano(read(state), 14, 22, 48, 9f, titles.drop(6)) { send("key\t$it") }

    private fun read(line: String): PianoState {
        val (flags, pitchClass, midi, chord) = line.split("\t")
        return PianoState(bit(flags, 0), bit(flags, 1), bit(flags, 2), pitchClass, midi, chord)
    }

    fun update(line: String) {
        piano.state = read(line)
        nudges = bit(line.substringBefore('\t'), 3)
    }

    @Composable
    override fun Compose(context: ComposeContext) {
        Row(context.modifier.fillMaxWidth().padding(start = 24.dp, end = 24.dp, bottom = 18.dp), Arrangement.spacedBy(18.dp), Alignment.Bottom) {
            Nudges(titles[0], titles[2], titles[3], "half")
            piano.Keys(Modifier.weight(1f).height(92.dp))
            Nudges(titles[1], titles[4], titles[5], "octave")
        }
    }

    @Composable
    private fun Nudges(title: String, upLabel: String, downLabel: String, event: String) {
        Column(Modifier.size(74.dp, 122.dp).alpha(if (nudges) 1f else 0.35f), Arrangement.spacedBy(5.dp), Alignment.CenterHorizontally) {
            Fitted(title.uppercase(), nudgeText)
            Column(Modifier.weight(1f).fillMaxWidth().clip(box).background(Color.White.copy(alpha = 0.7f))
                .border(0.7.dp, Color.Black.copy(alpha = 0.07f), box)) {
                for (up in listOf(true, false)) {
                    if (!up) Box(Modifier.fillMaxWidth().height(0.75.dp).background(Color.Black.copy(alpha = 0.08f)))
                    Box(Modifier.weight(1f).fillMaxWidth().clickable(nudges, role = Role.Button) { send("$event\t${if (up) 1 else -1}") }
                        .semantics { contentDescription = if (up) upLabel else downLabel }, Alignment.Center) {
                        Box(Modifier.size(32.dp).background(Color.Black.copy(alpha = 0.045f), CircleShape), Alignment.Center) {
                            Icon(if (up) AriaIcons.triangleUp else AriaIcons.triangleDown, 20, Color.Black.copy(alpha = 0.55f))
                        }
                    }
                }
            }
        }
    }

    private companion object {
        val box = RoundedCornerShape(13.dp)
        val nudgeText = TextStyle(fontSize = 8.5.sp, fontWeight = FontWeight.SemiBold, letterSpacing = 0.4.sp, color = Color.Black.copy(alpha = 0.42f))
    }
}

/**
 * As tall as the navigation bar or taskbar, under the tablet panel (BUG-063). The reader is
 * drawn edge to edge and the tablet has no tool bar there, so without it the panel's last row
 * (the drum pad's Additional Percussion and Show more, the bottom of the keys) sits under the
 * system buttons.
 */
@Keep
class AriaNavigationBarSpace : ContentComposer {
    @Composable
    override fun Compose(context: ComposeContext) {
        Spacer(context.modifier.fillMaxWidth().windowInsetsBottomHeight(WindowInsets.navigationBars))
    }
}
