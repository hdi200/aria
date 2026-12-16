package aria.skip

import androidx.annotation.Keep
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
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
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
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import skip.ui.ComposeContext
import skip.ui.ContentComposer

// The instrument picker, for a new score and for a score's own instruments. Written in Compose
// because opening and searching the translated SwiftUI one froze mid-range phones for 0.1 to
// 0.4 s. Phones show one list with the chosen instruments under it, tablets four columns in a
// card that Swift draws. Swift hands over the catalog once and the tray's contents as they change
// (AndroidKotlinView.swift); taps go back as events. iOS uses the Swift one (AddInstrumentSheet),
// so a change to the look goes in both.
@Keep
class AriaInstrumentPicker(labels: String, state: String, private val send: (String) -> String) : ContentComposer {
    private class Choice(val raw: String, val title: String)
    private class Instrument(val index: Int, val id: String, val name: String, val detail: String,
                             val category: String, val genres: List<String>,
                             val clef: String, val staff: String, val transposition: String, val playback: String) {
        val search = (listOf(name, id, category) + genres).joinToString("\n").lowercase()
    }
    private data class Item(val id: String, val name: String, val detail: String, val clef: String)

    private val inScore: Boolean
    private val strings: List<String>
    private val genres: List<Choice>
    private val categories: List<Choice>
    private val instruments: List<Instrument>
    private var genre by mutableStateOf("")
    private var category by mutableStateOf("")
    private var query by mutableStateOf("")
    private var button by mutableStateOf("")
    private var heading by mutableStateOf("")
    /** The chosen instruments, or the score's own. */
    private var tray by mutableStateOf(emptyList<Item>())
    /** Tablets: the widths of the edge, genres, categories and chosen instruments. */
    private var columns by mutableStateOf(emptyList<Dp>())
    /** Tablets: the instrument last tapped, shown in detail. */
    private var focused by mutableStateOf(0)

    init {
        val lines = labels.split("\n").map { it.split("\t") }
        strings = lines.first { it[0] == "S" }.drop(2)
        inScore = lines.first { it[0] == "S" }[1] == "1"
        genres = lines.filter { it[0] == "G" }.map { Choice(it[1], it[2]) }
        categories = lines.filter { it[0] == "C" }.map { Choice(it[1], it[2]) }
        instruments = lines.filter { it[0] == "I" }.mapIndexed { index, f ->
            Instrument(index, f[1], f[2], f[3], f[4], f[5].split("|"), f[6], f[7], f[8], f[9])
        }
        genre = genres[0].raw
        category = categories[0].raw
        update(state)
    }

    fun update(state: String) {
        val lines = state.split("\n").map { it.split("\t") }
        button = lines[0][0]
        heading = lines[0][1]
        columns = lines[0].drop(2).map { it.toFloat().dp }
        tray = lines.drop(1).map { Item(it[0], it[1], it[2], it[3]) }
    }

    // genres[1] and categories[0] are the two "all" choices.
    private val inGenre by derivedStateOf {
        val wanted = query.trim().lowercase()
        instruments.filter {
            (genre == genres[1].raw || genre in it.genres) && (wanted.isEmpty() || wanted in it.search)
        }
    }
    private val shownCategories by derivedStateOf {
        val present = inGenre.mapTo(HashSet()) { it.category }
        categories.filterIndexed { index, choice -> index == 0 || choice.raw in present }
    }
    private val shown by derivedStateOf {
        if (category == categories[0].raw || shownCategories.none { it.raw == category }) inGenre
        else inGenre.filter { it.category == category }
    }

    @Composable
    override fun Compose(context: ComposeContext) = if (columns.isEmpty()) Phone(context.modifier) else Tablet(context.modifier)

    @Composable
    private fun Phone(modifier: Modifier) {
        val page = MaterialTheme.colorScheme.background
        Column(modifier.fillMaxSize().background(page)) {
            Header()
            SearchField()
            Strip(34.dp, 8.dp, page) {
                for (choice in genres) {
                    val on = choice.raw == genre
                    Label(choice.title, 14, FontWeight.SemiBold, if (on) Color.White else ink,
                        Modifier.clip(CircleShape).background(if (on) accent else fill)
                            .choice(on) { genre = choice.raw; category = categories[0].raw }
                            .height(34.dp).padding(horizontal = 14.dp))
                }
            }
            Spacer(Modifier.height(8.dp))
            if (query.isEmpty()) {
                Strip(30.dp, 6.dp, page) {
                    for (choice in shownCategories) {
                        val on = choice.raw == category
                        Label(choice.title, 13, FontWeight.Medium, if (on) accent else muted,
                            Modifier.clip(CircleShape).background(if (on) accentSoft else Color.Transparent)
                                .border(0.75.dp, if (on) accent.copy(alpha = 0.35f) else outline, CircleShape)
                                .choice(on) { category = choice.raw }
                                .height(30.dp).padding(horizontal = 11.dp))
                    }
                }
                Spacer(Modifier.height(6.dp))
            }
            Line()
            LazyColumn(Modifier.weight(1f).fillMaxWidth()) {
                items(shown, key = { it.index }, contentType = { 0 }) { InstrumentRow(it) }
            }
            if (!inScore) {
                Line()
                Tray()
            } else if (tray.isNotEmpty()) {
                Line()
                ScoreTray()
            }
        }
    }

    @Composable
    private fun Header() {
        Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 16.dp),
            verticalAlignment = Alignment.CenterVertically) {
            Text(strings[0], Modifier.widthIn(min = 58.dp).clickable(role = Role.Button) { send("close") },
                style = style(16, FontWeight.Medium, accent))
            Box(Modifier.weight(1f).padding(horizontal = 8.dp), contentAlignment = Alignment.Center) {
                Fitted(strings[1], style(17, FontWeight.SemiBold, ink))
            }
            val ready = inScore || tray.isNotEmpty()
            Label(button, 13, FontWeight.SemiBold, Color.White,
                Modifier.alpha(if (ready) 1f else 0.45f).clip(RoundedCornerShape(7.dp)).background(accent)
                    .clickable(enabled = ready, role = Role.Button) { send("done") }
                    .height(34.dp).widthIn(min = 76.dp).padding(horizontal = 8.dp))
        }
    }

    @Composable
    private fun SearchField() {
        Row(Modifier.padding(start = 14.dp, end = 14.dp, bottom = 10.dp).fillMaxWidth().height(44.dp)
            .background(fill, RoundedCornerShape(11.dp)).padding(horizontal = 14.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Icon(AriaIcons.search, 16, subtle)
            SearchText(strings[2], FontWeight.Normal, 16.dp)
            if (query.isNotEmpty()) Icon(AriaIcons.clear, 16, subtle, Modifier.clickable(role = Role.Button) { query = "" }
                .semantics { contentDescription = strings[3] })
        }
    }

    @Composable
    private fun RowScope.SearchText(hint: String, weight: FontWeight, start: Dp) {
        BasicTextField(query, { query = it }, Modifier.weight(1f).padding(start = start), singleLine = true,
            textStyle = style(16, weight, ink), cursorBrush = SolidColor(accent),
            decorationBox = { field ->
                Box(contentAlignment = Alignment.CenterStart) {
                    if (query.isEmpty()) Text(hint, style = style(16, weight, ink.copy(alpha = 0.38f)), maxLines = 1)
                    field()
                }
            })
    }

    /** A sideways strip with the fade and arrow until it is first scrolled. */
    @Composable
    private fun Strip(height: Dp, spacing: Dp, page: Color, content: @Composable () -> Unit) {
        val scroll = rememberScrollState()
        var touched by remember { mutableStateOf(false) }
        val hint by remember {
            derivedStateOf {
                if (scroll.value > 0) touched = true
                !touched && scroll.maxValue in 1 until Int.MAX_VALUE
            }
        }
        Box(Modifier.fillMaxWidth().height(height)) {
            Row(Modifier.horizontalScroll(scroll).padding(horizontal = 14.dp),
                horizontalArrangement = Arrangement.spacedBy(spacing)) { content() }
            if (hint) Row(Modifier.align(Alignment.CenterEnd).fillMaxHeight()) {
                Box(Modifier.width(20.dp).fillMaxHeight()
                    .background(Brush.horizontalGradient(listOf(page.copy(alpha = 0f), page.copy(alpha = 0.96f)))))
                Box(Modifier.width(24.dp).fillMaxHeight().background(page.copy(alpha = 0.96f)),
                    contentAlignment = Alignment.Center) { Icon(AriaIcons.right, 13, accent.copy(alpha = 0.72f)) }
            }
        }
    }

    @Composable
    private fun InstrumentRow(instrument: Instrument, tablet: Boolean = false) {
        Column(Modifier.fillMaxWidth().clickable(role = Role.Button) { focused = instrument.index; send("add\t${instrument.index}") }) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp).heightIn(min = 32.dp),
                verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f).padding(end = if (tablet) 5.dp else 0.dp), verticalArrangement = Arrangement.spacedBy(if (tablet) 3.dp else 2.dp)) {
                    Text(instrument.name, style = style(16, FontWeight.SemiBold, ink))
                    Text(instrument.detail, style = style(13, if (tablet) FontWeight.Medium else FontWeight.Normal, muted))
                }
                Icon(AriaIcons.plus, 22, subtle)
            }
            Line(16.dp)
        }
    }

    @Composable
    private fun Tray() {
        Column(Modifier.fillMaxWidth().background(trayFill)) {
            Row(Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 6.dp),
                verticalAlignment = Alignment.CenterVertically) {
                Text(heading, Modifier.weight(1f), style = style(13, FontWeight.SemiBold, muted))
                if (tray.isNotEmpty()) Text(strings[3], Modifier.clickable(role = Role.Button) { send("clear") },
                    style = style(13, FontWeight.Medium, red))
            }
            if (tray.isEmpty()) {
                Row(Modifier.fillMaxWidth().heightIn(min = 52.dp), verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally)) {
                    Icon(AriaIcons.tap, 15, subtle)
                    Text(strings[4], style = style(14, FontWeight.Normal, subtle))
                }
            } else {
                Reorderable(Modifier.heightIn(max = 160.dp).verticalScroll(rememberScrollState()), 52.dp, 72.dp) { item, held -> ChosenRow(item, held) }
            }
        }
    }

    /**
     * The chosen instruments, one `rowHeight` and a line each. Dragging a row by its left end moves
     * it with the finger; letting go off the rows puts it back (as ReorderPreview does in Swift).
     */
    @Composable
    private fun Reorderable(modifier: Modifier, rowHeight: Dp, line: Dp, row: @Composable (Item, Boolean) -> Unit) {
        var held by remember { mutableStateOf<String?>(null) }
        var order by remember { mutableStateOf<List<Item>?>(null) }
        val haptics = LocalHapticFeedback.current
        val rows = order ?: tray
        Column(modifier.pointerInput(Unit) {
            awaitEachGesture {
                val down = awaitFirstDown()
                val step = (rowHeight + 1.dp).toPx()
                val from = (down.position.y / step).toInt()
                if (down.position.x > 52.dp.toPx() || from !in tray.indices) return@awaitEachGesture
                down.consume()
                val item = tray[from]
                held = item.id
                order = tray
                haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                var inside = true
                var dropped = false
                try {
                    while (true) {
                        val change = awaitPointerEvent().changes.firstOrNull { it.id == down.id } ?: break
                        inside = change.position.y >= 0 && change.position.y < tray.size * step &&
                            change.position.x >= 0 && change.position.x < size.width
                        val now = order ?: break
                        val to = (change.position.y / step).toInt()
                        if (inside && to in now.indices && now[to].id != item.id && now.size == tray.size) {
                            order = now.filter { it.id != item.id }.toMutableList().also { it.add(to, item) }
                        }
                        change.consume()
                        if (!change.pressed) { dropped = inside; break }
                    }
                } finally {
                    val end = order?.indexOfFirst { it.id == item.id } ?: -1
                    if (dropped && end >= 0 && end != from) {
                        order?.let { tray = it }
                        send("move\t${item.id}\t$end")
                    }
                    held = null
                    order = null
                }
            }
        }) {
            rows.forEachIndexed { index, item ->
                row(item, item.id == held)
                if (index < rows.size - 1) Line(line)
            }
        }
    }

    private fun Modifier.lifted(on: Boolean) =
        if (on) background(accent.copy(alpha = 0.08f)).border(1.5.dp, accent.copy(alpha = 0.45f)) else this

    @Composable
    private fun ChosenRow(item: Item, lifted: Boolean) {
        Row(Modifier.fillMaxWidth().height(52.dp).lifted(lifted)
            .padding(horizontal = 16.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.width(20.dp), contentAlignment = Alignment.Center) { Icon(AriaIcons.grip, 13, subtle) }
            Box(Modifier.size(24.dp, 28.dp), contentAlignment = Alignment.Center) {
                Text(item.clef, Modifier.clearAndSetSemantics {}, style = style(20, FontWeight.Normal, Color.Black), maxLines = 1, softWrap = false)
            }
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(1.dp)) {
                Text(item.name, style = style(15, FontWeight.SemiBold, ink), maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(item.detail, style = style(12, FontWeight.Normal, muted), maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            Icon(AriaIcons.clear, 20, Color(60, 60, 67, 77), Modifier.clickable(role = Role.Button) { send("remove\t${item.id}") }
                .semantics { contentDescription = strings[5].replace("{0}", item.name) })
        }
    }

    /** "In Score": the score's instruments as pills; the last one can't be removed. */
    @Composable
    private fun ScoreTray() {
        Column(Modifier.fillMaxWidth().background(trayFill)) {
            Text(heading, Modifier.padding(horizontal = 16.dp, vertical = 8.dp), style = style(13, FontWeight.SemiBold, muted))
            Box(Modifier.padding(vertical = 10.dp)) {
                Strip(30.dp, 8.dp, MaterialTheme.colorScheme.background) {
                    for (item in tray) Row(Modifier.height(30.dp).background(pill, CircleShape).padding(horizontal = 10.dp),
                        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text(item.name, style = style(13, FontWeight.SemiBold, ink), maxLines = 1)
                        val free = tray.size > 1
                        Icon(AriaIcons.cross, 10, if (free) muted else subtle,
                            Modifier.clickable(enabled = free, role = Role.Button) { send("remove\t${item.id}") }
                                .semantics { contentDescription = strings[5].replace("{0}", item.name) })
                    }
                }
            }
        }
    }

    // Tablets

    @Composable
    private fun Tablet(modifier: Modifier) {
        val (edge, genreWidth, categoryWidth, chosenWidth) = columns
        Column(modifier.fillMaxSize()) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 22.dp, vertical = 16.dp), Arrangement.SpaceBetween, Alignment.CenterVertically) {
                Text(strings[0], Modifier.widthIn(min = 104.dp).clickable(role = Role.Button) { send("close") },
                    style = style(16, FontWeight.Medium, accent))
                Box(Modifier.weight(1f, fill = false).padding(horizontal = 8.dp)) { Fitted(strings[1], style(17, FontWeight.SemiBold, ink)) }
                val ready = inScore || tray.isNotEmpty()
                Label(button, 15, FontWeight.SemiBold, Color.White,
                    Modifier.alpha(if (ready) 1f else 0.45f).clip(RoundedCornerShape(7.dp)).background(accent)
                        .clickable(enabled = ready, role = Role.Button) { send("done") }
                        .height(34.dp).widthIn(min = 104.dp).padding(horizontal = 14.dp))
            }
            Row(Modifier.padding(start = edge, end = edge, bottom = 12.dp).fillMaxWidth().height(42.dp)
                .background(fill, RoundedCornerShape(10.dp)).padding(horizontal = 12.dp),
                Arrangement.spacedBy(10.dp), Alignment.CenterVertically) {
                Icon(AriaIcons.search, 16, subtle)
                SearchText(strings[6], FontWeight.Medium, 8.dp)
            }
            Row(Modifier.weight(1f).fillMaxWidth()) {
                Column(Modifier.width(genreWidth).fillMaxHeight().background(Color(0.82f, 0.86f, 0.91f)).verticalScroll(rememberScrollState())) {
                    for (choice in genres) {
                        val on = choice.raw == genre
                        Box(Modifier.fillMaxWidth().height(42.dp).background(if (on) accent.copy(alpha = 0.16f) else Color.Transparent)
                            .choice(on) { genre = choice.raw; category = categories[0].raw }.padding(start = 14.dp, end = 22.dp),
                            Alignment.CenterStart) { Shrinking(choice.title, style(16, FontWeight.Normal, ink)) }
                    }
                }
                Edge()
                Column(Modifier.width(categoryWidth).fillMaxHeight().verticalScroll(rememberScrollState()).padding(12.dp),
                    Arrangement.spacedBy(4.dp)) {
                    for (choice in shownCategories) {
                        val on = choice.raw == category
                        Box(Modifier.fillMaxWidth().height(44.dp).clip(RoundedCornerShape(9.dp))
                            .background(if (on) accentSoft else Color.Transparent)
                            .choice(on) { category = choice.raw }.padding(horizontal = 12.dp),
                            Alignment.CenterStart) { Shrinking(choice.title, style(15, FontWeight.Medium, if (on) accent else ink)) }
                    }
                }
                Edge()
                LazyColumn(Modifier.weight(1f).fillMaxHeight().background(MaterialTheme.colorScheme.background)) {
                    items(shown, key = { it.index }, contentType = { 0 }) { InstrumentRow(it, true) }
                }
                Edge()
                Column(Modifier.width(chosenWidth).fillMaxHeight().background(trayFill).verticalScroll(rememberScrollState()).padding(16.dp),
                    Arrangement.spacedBy(14.dp)) {
                    Text(heading, style = style(15, FontWeight.SemiBold, ink))
                    Reorderable(Modifier.card(10.dp).heightIn(min = if (inScore) 160.dp else 0.dp), 42.dp, 0.dp) { item, held -> TabletChosenRow(item, held) }
                    Details(instruments[focused])
                }
            }
        }
    }

    @Composable
    private fun Edge() = Box(Modifier.width(1.dp).fillMaxHeight().background(separator))

    /** Shrinks a little to fit its column, then is cut short. */
    @Composable
    private fun Shrinking(text: String, style: TextStyle) =
        Text(text, style = style, maxLines = 1, overflow = TextOverflow.Ellipsis,
            autoSize = TextAutoSize.StepBased(style.fontSize * 0.84f, style.fontSize))

    private fun Modifier.card(corner: Dp) =
        fillMaxWidth().clip(RoundedCornerShape(corner)).background(Color.White).border(1.dp, cardBorder, RoundedCornerShape(corner))

    @Composable
    private fun TabletChosenRow(item: Item, lifted: Boolean) {
        val free = !inScore || tray.size > 1
        Row(Modifier.fillMaxWidth().height(42.dp).lifted(lifted).padding(start = 10.dp, end = 8.dp),
            verticalAlignment = Alignment.CenterVertically) {
            Icon(AriaIcons.grip, 14, subtle, Modifier.padding(end = 8.dp))
            Text(item.name, Modifier.weight(1f), style = style(15, FontWeight.SemiBold, MaterialTheme.colorScheme.onBackground))
            Icon(if (inScore) AriaIcons.minus else AriaIcons.cross, 18, if (inScore) Color(0xFFFF3B30) else subtle,
                Modifier.padding(start = 2.dp).alpha(if (free) 1f else 0.35f).clickable(enabled = free, role = Role.Button) { send("remove\t${item.id}") }
                    .semantics { contentDescription = strings[5].replace("{0}", item.name) })
        }
    }

    @Composable
    private fun Details(instrument: Instrument) {
        Column(Modifier.card(12.dp).padding(14.dp), Arrangement.spacedBy(14.dp)) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text(instrument.name, Modifier.weight(1f), style = style(18, FontWeight.Bold, MaterialTheme.colorScheme.onBackground))
                Icon(AriaIcons.star, 16, subtle)
            }
            val size = if (columns.last() < 220.dp) 13 else 14 // "Transposition" and "Concert" fit side by side.
            val kind = categories.firstOrNull { it.raw == instrument.category }?.title ?: ""
            for ((title, value) in listOf(strings[7] to kind, strings[8] to instrument.staff, strings[9] to instrument.transposition,
                strings[10] to instrument.playback)) {
                Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween, Alignment.CenterVertically) {
                    Text(title, Modifier.padding(end = 4.dp), style = style(size, FontWeight.Medium, ink))
                    Text(value, style = style(size, FontWeight.Medium, muted), textAlign = TextAlign.End)
                }
            }
            Column(Modifier.card(8.dp).padding(10.dp), Arrangement.spacedBy(8.dp)) {
                Text(instrument.name, style = style(13, FontWeight.SemiBold, ink))
                Box(Modifier.height(17.dp), Alignment.CenterStart) {
                    Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                        repeat(5) { Box(Modifier.fillMaxWidth().height(1.dp).background(Color.Black.copy(alpha = 0.42f))) }
                    }
                    Glyph(instrument.clef, style(20, FontWeight.Normal, Color.Black), 0f, MaterialTheme.colorScheme.onBackground,
                        Modifier.padding(start = 6.dp).clearAndSetSemantics {})
                }
            }
        }
    }

    private fun Modifier.choice(on: Boolean, tap: () -> Unit) =
        clickable(role = Role.Button, onClick = tap).semantics { selected = on }

    @Composable
    private fun Label(text: String, size: Int, weight: FontWeight, color: Color, modifier: Modifier) {
        Box(modifier, contentAlignment = Alignment.Center) { Text(text, style = style(size, weight, color), maxLines = 1) }
    }

    @Composable
    private fun Line(start: Dp = 0.dp) {
        Box(Modifier.padding(start = start).fillMaxWidth().height(1.dp).background(separator))
    }

    private companion object {
        val accent = Color(0xFF007AFF)
        val accentSoft = accent.copy(alpha = 0.10f)
        val ink = Color(0.12f, 0.12f, 0.14f)
        val muted = Color(0.42f, 0.42f, 0.46f)
        val subtle = Color(0.67f, 0.67f, 0.72f)
        val fill = Color(120, 120, 128, 41)
        val outline = Color(60, 60, 67, 74)
        val separator = Color(236, 235, 245)
        val trayFill = Color(242, 242, 247)
        val cardBorder = Color(0.88f, 0.89f, 0.92f)
        val pill = Color(118, 118, 128, 31)
        val red = Color(0xFFFF3B30).copy(alpha = 0.78f)

        private val styles = HashMap<Triple<Int, FontWeight, Color>, TextStyle>()
        fun style(size: Int, weight: FontWeight, color: Color): TextStyle = styles.getOrPut(Triple(size, weight, color)) {
            TextStyle(fontSize = size.sp, fontWeight = weight, color = color)
        }
    }
}
