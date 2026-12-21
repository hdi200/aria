# To test

Remaining device checks. Remove an item once it passes. Confirmed failures are tracked in
[MuseReaderiOS/FEATURE_REQUESTS_AND_BUGS.md](MuseReaderiOS/FEATURE_REQUESTS_AND_BUGS.md).

Checks for features that have been out for a few weeks without a user report are dropped: real users,
Play vitals and App Store crash reports cover them. The older sections left are bugs whose backlog
status is still "Needs device QA" or "Confirmed", and the Share to Aria flow, which has never run on a
device.


## Loops across pages (December 20, iOS and Android; IOS-079)

Use a score of three or more pages, in View mode, with follow playback on. Check on a phone and on a tablet, and in
two-page view.

- [ ] **Extend from a held bar.** Hold a bar near the end of page 1: Play from here and Loop measure show as before, and
  "Extend…" sits at the end of the bar. Tap it: the purple "Extend loop: tap the last bar" banner shows and the bar
  stays outlined. Turn to page 2 (tap the right side beside the music, or swipe) and tap a bar: the loop is outlined on
  both pages, Loop range · Tempo ramp shows once, and "Extend…" sits on the new last bar.
- [ ] **Extend a dragged range.** Drag over two bars, tap "Extend…", and tap a bar two pages on: every bar in between
  is outlined, on each page. Tap a bar before the loop's first bar instead: that bar becomes the first.
- [ ] **Edge bars and cancel.** While extending, hold the last bar of a system at the page's right edge: it becomes the
  last bar (a tap there would turn the page). Cancel on the banner leaves the loop as it was.
- [ ] **Playback.** Tap Loop range on a loop over pages 1–2 (and over 1–3): it plays from the first bar (with count-in
  if on), the page turns forward, and at each repeat it goes straight back to page 1 with no blank page. Scroll away
  while it plays: it follows again at the next repeat. End loop stops it.
- [ ] **Two-page view and Duo book pose.** A loop over pages 2–3 in a 2–3 spread doesn't turn; one over 2–5 turns by
  spreads and comes back.
- [ ] **Tempo Ramp.** Start a ramp on a two-page loop: the speed steps up at each repeat and the pages turn as above.
- [ ] **Hidden while playing.** "Extend…" doesn't show while the loop or the score plays.
- [ ] **VoiceOver / TalkBack.** "Extend loop" is read as a button with its hint; the loop button reads its bars and
  pages ("6 measures, pages 1 to 2").
- [ ] **As before.** A loop on one page, Loop measure, and Play from here work as before; tapping the music still
  clears a loop that isn't playing.


## Setlist keys (December 20, iOS and Android; IOS-078)

Use a tune whose library key you have set (say Bb) and put it in two setlists, "Sunday gig" and "Other".

- [ ] **Own key.** Open it from "Sunday gig" and pick G: the key button shows a list mark. Close, reopen from "Sunday gig":
  it opens in G. Open it from the library and from "Other": both still open in Bb.
- [ ] **Library key by default.** In "Other" (no setlist key) it opens in Bb. Change the key in the library to A: "Other"
  now opens in A, "Sunday gig" still in G.
- [ ] **Reset.** In "Sunday gig", open the key picker: its title is "Key in Sunday gig" and the first row is "Use Library
  Key (A)". Tap it: the score shows A, the list mark goes, and the tune follows the library key again.
- [ ] **Original key.** In a setlist, pick the score's original key while the library key differs: it sticks for that
  setlist.
- [ ] **Badge.** The setlist's list and grid (phone and tablet) show "G" with a list mark on that tune only.
- [ ] **Paging through.** Swipe to the next and previous tune in the setlist (including the preloaded next one): each opens
  in its setlist key, or its library key.
- [ ] **Edit.** Switch to Edit in a setlist key, edit, save, close: the file is saved in its written key and opens unchanged
  in desktop MuseScore 4.7.x; back in View the setlist key returns.
- [ ] **Rename and replace.** Rename the score, and replace it (import a file over it): the setlist key stays. Remove the
  tune from the setlist and add it back: no key. Reorder the setlist: keys stay with their tunes.
- [ ] **Share.** Share "Sunday gig" as PDF (single and combined) and as MusicXML: the tune is in G, tunes without a key in
  their library key. Share as .mscz: the original file. Then open the tune from the setlist: it shows G, not doubled.
  (MusicXML needs the new engine build.)
- [ ] **Old setlists.** After updating from the App Store build, existing setlists and their order are all there.
- [ ] **Android.** The key button's dropdown shows "Use Library Key (…)" above the keys when the setlist has its own key.


## Hidden controls stay hidden across a setlist (December 20, iOS and Android; BUG-083)

- [ ] **Next and previous.** Open a setlist, tap the score to hide the controls, then turn past the last page to the next
  tune and back: the controls stay hidden. Tap the score: they come back, and then stay showing on the next tune.
- [ ] **During playback.** Hide the controls while a tune plays, then go to the next tune: playback stops and the next
  tune opens with the controls still hidden.
- [ ] **As before.** Opening a setlist or a single score shows the controls. Pausing or stopping playback still shows them.

## Scores with "&" in the name open (December 20, iOS and Android; BUG-082)

- [ ] **From desktop.** Save a score in desktop MuseScore as "Salt & Pepper.mscz" and import it (Files, Open In, share):
  it shows in the library with its title and opens.
- [ ] **New score.** Create a new score titled "Tom & Jerry": it opens, and after editing, closing and reopening it still
  opens. Duplicate it: the copy opens too.
- [ ] **Edit Info.** Change a score's title to "Salt & Pepper" in Edit Info: it saves, shows the new title, and reopens.
- [ ] **Setlists and folders.** Put the score in a setlist and a folder whose names have "&", and open it from there.
- [ ] **As before.** Ordinary scores, .mxl files and the "Salt & Pepper" score after a round trip still open in desktop
  MuseScore 4.7.x.

## Selection's … button next to the selection (December 20, Android; BUG-081)

- [ ] **Scrolled page.** In Edit on a tablet, scroll halfway down a page and tap a note, then a bar: the blue … sits just
  above the selection's right end, not far below it.
- [ ] **While scrolling.** With a bar selected, scroll up and down slowly: the … moves with the bar and stays beside it.
- [ ] **Second page and Extend Selection.** Same on page 2, and after Extend Selection across a page turn. Also on a phone,
  held upright and sideways, and with the tablet sideways.
- [ ] **iOS unchanged.** On an iPad, the … still sits beside a selection on a scrolled page.

## Every entered and tapped note sounds (December 20, iOS and Android; BUG-076)

Each note should sound once, never twice.

- [ ] **Last bar.** New score with one 4/4 bar. With the piano, enter eight quarter notes: all eight sound, including the
  4th and 8th, and one empty bar is added each time the last one fills up.
- [ ] **Last bar, other ways.** The same by tapping the staff in Note Entry, with a chord (Chord on), with a MIDI keyboard
  if there is one, and on a drum staff with the drum pad (the last hit sounds like a drum, not a piano).
- [ ] **First tap after entry.** Enter a few notes on the piano, then tap an earlier note on the page: it sounds on the first
  tap, and Select turns on as before. Tap another note: it sounds too.
- [ ] **As before.** Rests are silent, also in the last bar. Undo after the note that filled the bar removes the note and the
  added bar. While the score plays, tapping a note stays silent.

## Scanning drum charts (December 20, iOS and Android; BUG-077)

- [ ] **Drum-only page.** Scan or import a printed drum chart: it opens on a percussion staff from bar 1, with x hi-hats and
  cymbals. Bars with a % sign may still come out empty (BUG-079).
- [ ] **Sounds.** Play it: bass drum, snare and hi-hat sound as themselves. Also play the drum part of a scanned big band
  score; small round cue notes above the staff play as open hi-hat, which is a guess.
- [ ] **Not drums.** Scan a lead sheet: still a treble staff with its chords.

## Scan progress sheet (December 20, Android; BUG-075)

Passed on a rented Xiaomi 14 (debug build, December 20): a 3-page scan, large text, and a failed scan.

- [ ] **Release build, any phone:** scan a PDF of several pages. The sheet stays still from start to end.
- [ ] **German:** the same, and Cancel can be reached.
- [ ] **iPhone and iPad:** one scan; the sheet looks as before.

## Voice button in Select on tablets (December 20, iOS and Android; IOS-077)

Passed on the Android emulator at tablet sizes (December 20) with a hi-hat note, upright and sideways.

- [ ] **iPad:** in Edit, with Select on, tap a note. The voice button beside Undo shows the note's voice.
  Pick Voice 2: the note moves to voice 2 and stays selected. Undo puts it back.
- [ ] **Drums:** the same with a hi-hat or bass drum note.
- [ ] **Layout:** nothing overlaps in portrait or landscape, or at a small tablet's width. Repeats, Text and the other tools don't show the button.

## Video export Share on iPad (December 18, iOS; BUG-065)

Export a video, wait for Video ready, then tap Share.

- [ ] **iPadOS 17** (the reported version; a device or the iOS 17 simulator): the share popup opens, pointing at Share.
  Save Video saves it to Photos.
- [ ] **iPadOS 18+ and iPhone:** Share opens the share sheet as before; Share all (when one export makes several videos) sends them all.
- [ ] **Double tap** Share quickly: one share sheet, no warning or freeze. Dismiss it and tap Share again: it reopens.


## Big orchestral scores: staves past the bottom of the page (December 18, iOS and Android; BUG-064)

Make a score whose systems are taller than the page: a Symphony Orchestra or Concert Band template, then Layout → Page
Settings → Staff size 1.75 mm or more.

- [ ] **View mode.** Every page shows all staves down to the lowest (Contrabasses), none cut in half. Page Turn,
  Continuous Scroll and the two-page spread. A page that would be cut off is drawn taller and still fits the screen.
- [ ] **Edit mode.** Scroll down to the lowest staves; tap a rest there: the selection and the ⋯ button sit on it. Enter
  notes on the piano and with Note Entry taps on those staves; they land on the staff tapped.
- [ ] **Page changes size.** Change Staff size so the system fits the page, then back: the page shrinks to the paper and
  grows again, the selection stays on its note, nothing is cut off or offset.
- [ ] **Playback.** Play: the cursor covers the whole system, down to the lowest staff.
- [ ] **Exports unchanged.** Export PDF and PNG: pages are the normal paper size (cut off at the bottom, as desktop
  MuseScore prints). Open the saved file in desktop MuseScore 4.7.8: same page size and staff size as set in Aria.
- [ ] **Pencil annotations** on a taller page stay where drawn after closing and reopening the score.
- [ ] **Normal scores** look exactly as before.


## Score Paper (December 20, iOS and Android; IOS-076)

Settings → Score Paper, under Appearance. Changes how score pages look on screen only.

- [ ] **Default.** On an existing install it says White, and pages are white in Light and in Dark. The list is White,
  Off-White, Cream, Sepia, Gray, Black, Match Appearance, Custom; Match Appearance gives black pages in Dark, as before.
- [ ] **Colors.** Choose Cream, Sepia and Gray in turn and open a score: the paper has that color to the page edges and
  around the page in view mode, notes stay black. Zoom in: no white tiles or flashes (iPad).
- [ ] **Apart from dark mode.** Appearance Dark with Cream: dark menus, cream pages, black notes. Appearance Light with
  Black: light menus, black pages, white notes.
- [ ] **Editing.** On Cream and on Black: tap a note, select a range, enter notes, play. Selection, note preview and
  playback bar are readable (on Android the selection stays the darker blue on Black).
- [ ] **Custom.** Two sliders appear under the row; the circle follows them. At full Strength, notes are easy to read in
  every color. Close and reopen Aria: the color is kept.
- [ ] **Annotations.** Draw with the black pen on Black paper: the ink shows light. Switch to White: it is black again.
- [ ] **Files unchanged.** With Sepia, export PDF, PNG and a video, and save the score: all black on white, also in
  desktop MuseScore.
- [ ] **Layout.** The row and sliders fit on a small phone, in German, and with large text.
- [ ] **Piano keys (iOS).** In Dark, open note entry on an iPhone: the tops of the white keys are square, with no
  rounded gaps between them.


## Experimental dark mode (December 18, iOS and Android)

Settings → Appearance (Experimental): Light (default), Dark, Auto. Dark turns the chrome dark and inverts the score
pages on screen only: black paper, white notes, colored marks keep their hue.

- [ ] **Default.** On an existing install, Settings shows Appearance: Light, and nothing looks different from before,
  even with the phone in system Dark Mode.
- [ ] **Dark.** Choose Dark: Library, Settings, setlists and New Score turn dark at once, with readable text.
- [ ] **Reading.** Open a score: pages are black with white notes and staff lines; zoom in (iPad PDF tiles stay sharp
  and dark, no white tiles flashing). Page Turn, Continuous Scroll and the two-page spread all look the same.
- [ ] **Selection and playback.** In Edit, tap a note: the selection is blue, not orange. Select a range: the blue box
  reads. Play: the yellow playback bar and cursor are visible on the black page.
- [ ] **Edit panels.** Note entry panel, palettes, chord entry, text editing, Parts, Mixer, Export sheet: text and icons
  readable, selected buttons highlighted. Android's Kotlin note panel, tablet panel and piano stay light (known).
- [ ] **Files unchanged.** In Dark, edit and save a score, then export PDF, PNG and a video: all are black on white.
  Open the saved .mscz in desktop MuseScore 4.7.8: it looks as before (no colors changed).
- [ ] **Auto.** Choose Auto, then switch the system between Light and Dark (Control Center): Aria follows, including an
  open score. On Android an open score's chrome may update only after the next redraw (known).
- [ ] **Back to Light.** Choose Light: everything is as before, including share sheets and the document picker.


## Contact Support in Settings (December 17, iOS and Android)

- [ ] **iPhone and Android phone.** Settings shows a "Contact Support" row under Open Source Licenses, with
  support@ariascore.com under the title. Tap it: a new mail opens to support@ariascore.com, with the subject
  "Aria <version> (<build>), iOS". On Android the subject may say just "Aria, Android". Discard the draft.
- [ ] **iPad and Android tablet.** Same row as a card under Open Source Licenses, same mail draft.
- [ ] **Copy.** Long-press the row: Copy Email Address puts the address on the clipboard (paste it in Notes).
- [ ] **No mail app.** With no mail account (or Gmail disabled on Android), tapping doesn't crash and the address
  is still readable on the row.
- [ ] **Language.** Switch Aria to German: the row reads "Support kontaktieren".


## VoiceOver: piano keys (December 18, iOS; IOS-075)

In Edit, select a note on a pitched staff so the piano shows, then turn on VoiceOver.

- [ ] **Keys.** Slide a finger over the piano, then swipe right from its first key: each key is read from low to high,
  black keys included ("C4", "C sharp 4", "D4"). Only keys that are fully or mostly on screen are read.
- [ ] **Entering notes.** Turn on note entry and double-tap a key: that note goes in, and VoiceOver says the new note once,
  with no key name talking over it. Do the same with a black key, and with chord entry on (a second double-tap on the
  same key takes the note out).
- [ ] **Changing a note.** With note entry off and a note selected, double-tap a key: the note changes and is spoken.
- [ ] **Piano octave up / down.** The buttons above the keys move the piano an octave and say the range ("F4 to F5"). At
  the lowest and highest keys the button is dimmed. On a key, swiping up or down offers the same two actions.
- [ ] **iPad arrows beside the piano** say "Half Step Up", "Half Step Down", "Octave Up" and "Octave Down"; these move the
  selected note, not the piano.
- [ ] **The piano stays put.** Use Select Next to reach a much higher note: the keys don't move until you move them.
- [ ] **Size.** The octave buttons fit on iPhone upright and sideways, and on iPad, without covering anything.
- [ ] **Voice Control** (VoiceOver off): "Show names" shows the note names; "Tap F sharp 4" and "Tap G flat 4" press the key.
- [ ] **Another language.** In German, for example, the key names and octave buttons are translated and read well.
- [ ] **Without VoiceOver.** No octave buttons above the keys. Tapping white and black keys, dragging the piano sideways and
  following the selected note work as before.

## Piano keys in Select mode: note spelling (December 19, iOS and Android; BUG-072)

- [ ] **G major, Select on:** select a note and press F on the piano: it becomes F♮, not E♯. Undo, then press the black key
  between A and B: B♭, the same as in Note mode.
- [ ] **D major, Select on:** press C: C♮, not B♯.

## TalkBack: piano keys (December 19, Android; IOS-075)

The same as the VoiceOver piano section above, with TalkBack.

- [x] **Keys, entering notes, octave buttons, staying put** (phone and tablet emulators, TalkBack, debug build). Keys read
  from low to high with the black ones; double-tap enters the note. On the phone, where TalkBack's speech could be read
  on screen, the new note is spoken in full, also for the first key pressed from Select.
- [x] **Without TalkBack** (phone and tablet emulators): no octave buttons, the piano at its usual size.
- [ ] **A real phone,** with sound: the new note is spoken once and the note's own sound doesn't drown it.
- [ ] **Actions on a key:** TalkBack's actions menu offers Piano octave up and Piano octave down, and they work.
- [ ] **Chords:** with Build chord on, double-tap adds a note and a second double-tap on the same key removes it.
- [ ] **Another language,** for example German: key names and octave buttons are translated.
- [x] **Dragging and tapping** without TalkBack (phone emulator): the piano scrolls and settles, and keys enter notes.

## VoiceOver: spoken selection, announcements, score pages (December 17, iOS)

Turn on VoiceOver (Settings → Accessibility, or triple-click the side button if set up). The spoken
descriptions come from the engine and are English in every language for now.

- [ ] **Pages when reading.** Open a score in Page Turn. Swipe to the pages: VoiceOver says the title and
  "Page 1 of N". Swipe up and down with one finger: the page turns and the new page number is read. Double-tap:
  the controls show or hide. In a two-page spread it says "Page 1–2 of N". In Continuous Scroll, each page reads
  "Page 3 of N".
- [ ] **First selection without tapping.** Edit, with nothing selected: Select Next (the right chevron) is enabled.
  Double-tap it: the first note of the score is selected and VoiceOver says "Note; Pitch: …; Duration: …; Measure: 1;
  Beat: 1; Staff 1 (…)". Select some bars first instead: Next starts at the first note of those bars.
- [ ] **Stepping.** Double-tap Select Next a few times quickly: only the latest note is spoken, with no backlog.
  Select Previous goes back.
- [ ] **Edits.** Move a note's pitch up: the new pitch is spoken. Undo: "Undone", then the note. Redo: "Redone".
- [ ] **Not during playback.** Press Play while a note is selected: nothing talks over the music.
- [ ] **Buttons on the page.** While reading, set a loop (Practice): Loop range / End loop on the page can still be
  reached by swiping and works. In Edit with the Layout tools open, the break markers and the selection's options
  button are reachable too, and the page summary isn't there.
- [ ] **Messages.** Save a video export: "Video ready" is spoken. If autosave fails, "Not Saved" and the reason are
  spoken. Saving view mode says "Saved, View mode".
- [ ] **Without VoiceOver.** Select Next/Previous with nothing selected now selects the first note (it did nothing
  before). Otherwise nothing changes for sighted users.

## TalkBack: spoken selection, announcements, score pages (December 18, Android)

The same as the VoiceOver section above, with TalkBack (Settings → Accessibility → TalkBack). TalkBack's "Display
speech output" (TalkBack settings → Visual) shows what it says at the bottom of the screen.

- [x] **Selection and undo** (emulator, debug build). Edit → Select Next with nothing selected says "Note; Pitch: G5;
  Duration: Quarter; Voice: 1; Measure: 1; Beat: 1; Staff 1". ♯ says the new pitch; Undo says "Undone. Note; …".
- [x] **Page summary** (emulator). In Page Turn, touching the page says "Page 1 of N. <title>. Slider".
- [ ] **Turning pages.** On the page, swipe up and down with one finger (TalkBack's slider gesture): the page turns
  and the new page number is read. Not checked: the emulator can't make TalkBack gestures from the command line.
  If it doesn't turn, try TalkBack's actions menu (three-finger tap, or swipe up then right).
- [ ] **Double-tap** on the page shows or hides the controls.
- [ ] **Stepping quickly.** Double-tap Select Next several times fast: only the latest note is spoken.
- [ ] **Continuous Scroll.** Each page reads "Page 3 of N".
- [ ] **Messages.** "Video ready", "Not Saved" and "Saved, View mode" are spoken after what TalkBack was saying, not
  over it.
- [ ] **Without TalkBack.** Nothing changes for sighted users; reading-mode taps and swipes work as before.

## Tablet Edit panel above the navigation buttons (December 16, Android tablets; BUG-063)

With 3-button navigation, the bottom of the tablet Edit panel sat under the taskbar's back, home and recents buttons.

- [ ] **Drum pad.** Android tablet in landscape, 3-button navigation. Open a score with a drum kit, Edit, select a drum
  bar: Additional Percussion and Show more are above the buttons, and Show more opens the full list.
- [ ] **Piano.** Select a note on a pitched staff: the whole keyboard and the Half step and Octave buttons are above the
  buttons.
- [ ] **Gesture navigation and upright.** Switch to gesture navigation, then turn the tablet upright: the panel sits just
  above the handle or buttons, with no large gap.
- [ ] **Phone.** On a phone the Edit panel and tool bar look as before.

## Lyrics button under the arrow (December 15, Android phones)

On narrow phones (360 dp wide, such as the OPPO A38) the Text row's last button, Lyrics, is half hidden under the fading
"more" arrow at the right edge. In the 1.6.4 candidate a tap there did nothing; 1.6.3 opened Lyrics.

- [ ] **Narrow phone.** Edit, select a note, Text: tap the half-visible Lyrics under the arrow. The Lyrics panel opens with
  the keyboard up. Type a few syllables with Space between them: they land under the notes.
- [ ] **Other strips with the arrow** (the Note row's more tools, Expr, Layout, More): a button half under the arrow opens.
  Swiping the strip still scrolls it, and the arrow fades after the first swipe.
- [ ] **iOS unchanged.**

## "Editing should feel faster now!" message in 12 languages (December 15, Android)

The one-time Android 1.6.4 message now comes from the catalogs (`androidSpeedNotice.title` and
`.message`). It shows once, in the library, to installs from before `releaseDate` in
`AndroidEditingFixNotice.swift` (December 17, 2026, 12:00 AM Eastern).

- [ ] **English, phone and tablet.** On an install older than the release date, open Aria: the
  pop-up shows the owner's wording in three paragraphs, with Done. Close it and reopen Aria: it
  doesn't come back. A fresh install never shows it.
- [ ] **Other languages.** Clear the seen flag (`AndroidSpeedNotice.seen`) and set the app
  language to German, then Japanese, then Russian: title and message are translated, nothing is
  cut off, and the paragraphs are kept. Spot-check French spacing before "!".
- [ ] **First launch by opening a score.** Update over an old install by opening a score from
  Files: check whether the message is hidden by the score and lost (it is marked seen when shown).
- [ ] **iOS unchanged.** The message is Android-only; iOS shows nothing new.

## Whole-bar selection on a drum staff (December 15)

Engine change: rebuild the iOS render core and the Android engine first.

- [ ] **Drum bar 1 shows the drum pad (iOS and Android).** New score with Drum Kit and Flute, Edit
  mode, nothing in note input. Tap an empty part of the drum staff's first bar (the bar with the
  tempo marking) so the whole bar is highlighted: the drum pad shows, not the piano. Tap a pad:
  the drum goes in at the start of the bar.
- [ ] **Several drum bars.** Drag over bars 1 and 2 of the drum staff only: the drum pad shows.
- [ ] **Flute bars unchanged.** Select one or more whole flute bars: the piano shows.

## Kotlin Edit panel and instrument picker on tablets (December 15)

Android tablets now show Kotlin versions too (`MuseReaderAndroid/IOS_CHANGES.md` #179).

- [ ] Android tablet, both ways up: the Edit panel, the floating strip and the instrument card look as before.
- [ ] Android tablet: enter a few bars of real music, using the strip, the note tools, More Notes, the voice button, chords, and the half step and octave arrows.
- [ ] Android tablet: slide the piano to both ends. Tap a drum staff and back. Open Repeats, Text, Expression, Layout and More.
- [ ] Android tablet: add, search, remove and drag to reorder instruments, in a new score and in an open score. "Remove Instrument?" still asks first.
- [ ] Android phone: the piano and the instrument picker still work (they share code with the tablet now).
- [ ] iPad: the Edit panel, the floating strip's flat, natural and sharp, and the instrument card work as before.

## Kotlin Edit panel and instrument picker (December 15)

Android phones show new Kotlin versions; iOS keeps the Swift ones (`MuseReaderAndroid/IOS_CHANGES.md` #178).

- [ ] iPhone and iPad: the Edit panel slides in and out as before, the score is not covered by it, and every button in Note and Select works.
- [ ] iPhone and iPad: New Score > Add Instrument, and Add/Remove Instrument on an open score: add, reorder, remove. "Remove Instrument?" still asks first.
- [ ] Android phone: enter a few bars of real music with the new panel: lengths, dots, accidentals, chords, ties, rests, tuplets, voices, More Notes, undo and redo.
- [ ] Android phone: slide the piano up and down, including to both ends, and tap a black key right after.
- [ ] Android phone with a MIDI keyboard: the played keys light up and the piano follows them.
- [ ] Android phone: tap a drum staff. The drum pad appears; tap a normal staff and the piano is back.
- [ ] Android phone with TalkBack: every panel button, the picker's rows and the remove buttons are read out and work. (The piano keys were never readable.)

## Edit button and note strip (December 15)

Swift-only (`MuseReaderAndroid/IOS_CHANGES.md` #177).

- [ ] iPhone: in Edit, the note-length strip shows its fade and arrow when there is more to the right; the arrow fades out once you scroll it and at the end of the strip. Try portrait and landscape, and the other tool tabs that scroll sideways.
- [ ] iPhone and iPad: Edit and Done look and work as before.
- [ ] Android phone: the same arrow check. Tap Edit: the button turns into a checkmark at once, then the panel appears. Tap Edit and Done quickly several times: the button always matches the mode.
- [ ] Android phone: on page 3 tap Edit, then Done, several times. The score never shows page 1 and is never more than briefly blank. Repeat after editing a note, and on a score with a changed viewing key.
- [ ] Android tablet: the Edit button shows its icon and word correctly in both modes.

## Faster screens on Android (December 15)

Swift and skip-ui (`MuseReaderAndroid/IOS_CHANGES.md` #176). The skip-ui change touches the layout of every Android screen.

- [ ] iOS phone: open a score, go to page 3, tap Edit. It opens on page 3, zoomed in, with the same animation as before. Tap Done: the full page is back. Repeat after rotating.
- [ ] iPad: Edit and Done keep the page and zoom as before.
- [ ] Android phone: the same page 3 check, also after selecting a bar, in landscape, and with a single part open.
- [ ] Android tablet: library, reader, edit panels, mixer and sheets fill the screen as before, with nothing squashed or cut off.
- [ ] Android: the drum pad scrolls to the right place when it opens.
- [ ] Android with a MIDI keyboard: notes arrive without delay when it is connected before Edit, and when it is plugged in while editing.
- [x] **Cloud phones (December 15):** warm Edit tap A35 520 → 351 ms, A38 1101 → 783 ms.

## Entering edit mode (December 15)

Swift-only (`MuseReaderAndroid/IOS_CHANGES.md` #175).

- [ ] iOS: entering and leaving edit mode animates the score as before.
- [ ] Android: tap Edit and Done a few times on a phone and a tablet. The score switches at once with no half-drawn frame, and the edit panels still slide in.
- [x] **Cloud phone A35 (December 15):** warm entry about 765 → 615 ms, first entry 1.4 → 0.8 s, against the same tree without the change.

## Mixer faders (December 14)

Swift-only (`MuseReaderAndroid/IOS_CHANGES.md` #174). Run on iOS and Android with a score that has several instruments (`demos/Dawn.mscx`).

- [ ] While playing, drag an instrument's fader, its pan and Master. The sound follows during the drag, the dB label updates, and the level meters keep moving.
- [ ] Drag two faders at once with two fingers. Both sounds hold while dragging and after letting go.
- [ ] Mute, Solo, the centre-pan button and Reset work, also right after a drag.
- [ ] Change a fader, close the mixer at once and reopen it; then close and reopen the score. The mix is kept both times.
- [ ] Open a single part and change its mix. The full score's mix is unchanged.
- [ ] Tablet and Duo mixer layouts look the same as before. VoiceOver or TalkBack can still adjust a fader.
- [x] **Cloud phone A35 (December 14):** median frame while dragging 93–108 → 30–35 ms against the same tree without the change. The A38 is not measured.

## Instrument reorder follows the finger (December 14)

Swift-only (`MuseReaderAndroid/IOS_CHANGES.md` #173). A user found reordering instruments laggy on Android. Use a score with several instruments (`demos/Dawn.mscx` has 12).

- [ ] **Android, Instrument Layout** (Edit > Layout > Instrument Layout): drag a row by its grip. The row is tinted and moves to each row the finger crosses; the others shift. Let go: it stays there, with no jump back. The score shows the new order afterwards.
- [ ] **Android:** drag a row, then move the finger off the list (onto the title bar) and let go. The list goes back to its order and the score doesn't change.
- [ ] **Android:** two quick reorders in a row end in the right order in the list and the score; undo reverses them.
- [ ] **Android, New Score > Add Instrument:** add 4 instruments and reorder the Selected tray; Create Score uses that order. On a tablet also reorder the In Score list from edit mode.
- [ ] **iOS:** long-press drag in Instrument Layout still works; the row lands at once on drop and the score follows. The picker's Selected list reorders as before.
- [ ] **Cloud phone (A38):** time from finger up to the new order, against MENU_LAG_PHONE_TEST.md (0.55 s before).
- [ ] Known gap: a long list doesn't scroll while dragging near its edge, so moving the top instrument to the bottom of 12 may take two drags on a phone.

## Android top bar after playback and edits (December 14)

Swift-only (`MuseReaderAndroid/IOS_CHANGES.md` #172). The top bar no longer watches the playback duration on Android.

- [ ] **Android:** open a score, play a few seconds, stop. Enter edit mode and change a note.
  - The play button, time label, metronome and mixer look and work as before.
  - The time label shows the right duration once playback is ready again.
- [ ] **Android:** play, then pause and resume; the play/pause icon follows each time.
- [ ] **iOS:** the top bar's time label still counts during playback (unchanged path).

## A score with problems is backed up before Aria saves over it (December 14)

Swift-only (`ScoreReaderStateAutosave.swift`); shared with Android. Before, the backup counted as done before the copy ran: if the copy failed, the save went ahead and replaced the only untouched file. Now a failed backup stops the save, with "Aria couldn't back up the original score…" and Retry. The file on disk stays as it was and the edits stay in memory.

- [ ] **Normal case:** open a score that opens with a notation warning (a bar too long), edit it, and wait for the autosave. "Aria Backups" in the app's Documents has one new folder with the untouched file, and the library file has the edit. More edits don't add more backups.
- [ ] **Backup fails (iOS Simulator):**
  - Find the app's Documents folder with `xcrun simctl get_app_container booted <bundle id> data`.
  - Replace `Documents/Aria Backups` with a plain empty *file* of that name, so the backup can't create its folder.
  - Open a score with a warning, edit it, and wait for the autosave. The error message appears.
  - The library file is byte-for-byte unchanged (compare `shasum` before and after).
- [ ] **Retry after a failure:** delete that file, then tap Retry (or make another edit).
  - The new backup holds the original, pre-edit bytes (same `shasum` as before).
  - The library file now has the edits.
- [ ] **Clean scores:** a score that opened without warnings saves as before, with no backup and no message.

## Panel shadows drawn the cheap way on Android (December 14)

Swift-only (`MuseReaderAndroid/IOS_CHANGES.md` #170); no engine rebuild needed. Fewer offscreen buffers in edit mode on Android (emulator: 86 → 63, mixer open 100 → 67); iOS draws the same shadows as before.

- [ ] **Android phone or tablet, edit mode:** select a bar (blue "…" button), open a floating palette, the mixer, and drag the page scrubber: every panel still has its soft shadow, with no hard edges, dark boxes or clipped corners.
- [ ] **Cloud mid-range phone:** enter edit mode on Goldberg and make a few edits; compare frame times and memory with 1.6.3 (the emulator counts don't show speed).
- [ ] **iPad and iPhone:** the same panels look unchanged.

## Guitar bends after an undo or a delete (December 14; BUG-060)

Engine fix, so it needs apps built with the rebuilt engines (Android and iOS, December 14). Use `vtest/scores/guitarBend-4.mscz`, on both platforms.

- [ ] Change the time signature to 3/4 at bar 1, undo, then leave the score and reopen it. The bends on the tab staff look the same as before.
- [ ] Same again, but add an instrument after the undo. The app stays open.
- [ ] Select everything, delete, then leave the score. The app stays open.

## Slurs no longer crash after viewing a part (December 14; BUG-059)

Engine change (`ENGINE.md`, "Slurs left on removed or freed chords"): rebuild the Android engine and the iOS render core first. Checked under AddressSanitizer with the random-edit stress test on the slur scores; desktop 4.7.6 opens the files saved after a slur repair.

- [ ] **Play crash path:** open a score with slurs (Brassed Up, or any piece with phrase slurs), make a few edits in bars with slurs (make a triplet over a slurred note, delete a slurred note, paste over a slur), open a part, then switch back to the full score: no crash, and the slurs that remain are drawn normally.
- [ ] **Undo still works:** after those edits, undo each one: the slurs come back where they were.
- [ ] **Move a slur end:** select a slur and move its end to another note, then delete the note it used to end on, view a part and come back: no crash.
- [ ] **Desktop:** save the edited score and open it in desktop MuseScore 4.7.6 (and 4.7.8 if you have it): it opens without the "corrupted" prompt and the slurs look the same as in Aria.

## Bundled files are prepared off the main thread on Android (December 11; BUG-056 ANR)

Kotlin-only (`AriaAssets.kt`, `Main.kt`); no engine rebuild needed. Play vitals for 1.5.4 showed an ANR with the library screen waiting on a disk check for a bundled file. At launch a background thread copies the language catalogs and the score templates (normal priority, since the first screen waits for the catalogs), then the sound bank at background priority, and lookups of files already checked don't touch storage. The file list now comes from the build's `ios-manifest.txt` (one read, 6–9 ms) instead of walking the asset folders. Checked December 11 on a cloud OPPO A38, release builds, same source with and without the change: the update cleanup and the sound bank copy (205 MB, under 1 s) run on the `AriaAssets` thread, never the main thread; fresh-install launch 2.0 → 1.3 s; warm launch unchanged (0.79–0.83 s both); New Score > Piano opens its template.

- [ ] **Fresh install on a low-end phone (3 GB budget emulator or cloud phone):** open the app: the library appears without a freeze, the interface is in the phone's language, and `adb logcat -s AriaAssets` shows "extracted MuseScore_General.sf2 (206 MB)" a little after launch, not on the first play.
- [ ] **Right after launch:** tap New Score and pick Piano, Lead Sheet, String Quartet and Choir: each opens with its template's instruments. Then press play on a score: it plays (while the sound bank is still copying it may wait a moment; it must not freeze the screen for seconds).
- [ ] **App update over an older build:** install 1.6.2, open it once, then install this build over it and open it: no freeze on the library; logcat shows "app updated: kept N unchanged resource copies".
- [ ] **Language change:** Settings > Language to German and back: labels switch as before.

## Recently Opened keeps the right order (December 11)

Swift-only (`RecentDocumentsStore`, `ReaderRecentDocument`, `MuseReaderAppModel.refreshVisibleLibrary`, `LibraryView`); no engine rebuild needed. Shared with Android. Library sorted by **Recent** on both platforms.

- [ ] **Open during a refresh:** with a big library (50+ scores), send the app to the background and bring it back, then right away open a score near the bottom and close it: it is now at the top, and stays there after another background/foreground.
- [ ] **Setlist back-navigation:** open a setlist at song 1, swipe to 2, then 3, then back to 2, and close: order is 2, 3, 1 at the top of the library (thumbnail renders no longer reshuffle it).
- [ ] **Closing doesn't move other scores:** open A, close, open B, close, wait a few seconds: B is first, A second.
- [ ] **Never-opened scores:** import three scores at once without opening them: below the opened ones, the newest import is first, and the order is the same after relaunch and in the setlist "Add Scores" picker.

## No bar "…" menu beside the Repeats tools (December 9)

Swift-only; no engine rebuild needed.

- [ ] **iPad, and iPhone in portrait:** tap a bar so the Repeats tools open: only the repeat and jump buttons show, with no blue "…" at the end, and the row isn't cut off or shifted.
- [ ] **iPhone in landscape:** same check on the shorter landscape toolbar.
- [ ] **Bar menu still works:** the menu that pops up by the selected bar still offers Copy, Cut, Paste, Add Measure, Add Multiple Measures…, Convert to / Edit Pickup Measure (first bar), Delete Measure and Clear Measure, and each one works.
- [ ] **Android phone and tablet:** the Repeats tools for a selected bar show no "…" either.

## Android: a tap in Note Entry selects (December 21)

- [ ] **Android phone and tablet:** in Edit, tap Note, then tap a bar on the score: the bar is selected, no note is
  added, and the panel goes back to Select. Notes still go in from the piano at the cursor.
- [ ] **iOS unchanged:** after choosing Note Entry, a finger tap still places a note, and the Pencil works as before.

## Loop Extend… tag under the bar (December 20, iOS and Android; IOS-079)

- [ ] **Placement:** in View, hold a bar: Extend… sits just under that bar's system at its right end, covering no
  music. On a loop, it's under the loop's last bar.
- [ ] **Bottom of the page:** hold a bar in the page's last system: the tag goes above that system instead.
- [ ] **Android:** the Appearance menu shows a sun for Light and a moon for Dark, not warning triangles.

## What's New for December 22 (notice version 9): dark mode and Score Paper

To force it on a test install, set `UpdateNotice.seenVersion` to 8 and `UpdateNotice.v9.isExistingInstall` to true in
the app's defaults (add `UpdateNotice.v9.showsLanguages`, `.showsPercussion` and `.showsScanner` true for those pages),
then open a score.

- [ ] **iPhone and iPad:** page 1 is the dark mode page: NEW · DARK MODE badge, "Easier on the eyes.", the three papers
  (white, cream, black, labelled) in a dark frame, and the three icons (half circle, palette, document) with their
  labels, fitting without clipping in portrait and landscape, in Light and in Dark.
- [ ] **Missed pages:** with `showsPercussion` and `showsScanner` true, the percussion and scanning pages follow.
  With both false only the dark mode page and the list show. There's no languages page any more, even for anyone who
  missed the December 8 notice.
- [ ] **Also in this update:** Loops across pages, Setlist keys and (iPad and Android tablets only) Voice button on
  tablets, then Fixes: Silent notes, Scores with & in the name, Scanning drum charts. Android adds Edit menu
  placement, Top bar and Scan progress.
- [ ] **Languages:** German, Japanese and Russian: translated, and the headline, paper labels and icon labels don't
  clip.
- [ ] **Android phone and tablet:** the page fits above Next on a 780-dp-tall Galaxy (compact layout); the contrast and
  palette icons draw (no missing-icon warning). Settings → Appearance also shows its half-circle icon now.
- [ ] **Audience:** an install made on or after December 22, 12:00 AM Eastern doesn't see it. Android's one-time
  edit-fix message still goes only to installs from before November 27.

## What's New for December 8 (notice version 8)

To force it on a test install, set `UpdateNotice.seenVersion` to 7 and `UpdateNotice.v8.isExistingInstall` to true in the app's defaults (add `UpdateNotice.v8.showsPercussion` and `UpdateNotice.v8.showsScanner` true for those pages), then open a score.

- [ ] **iPhone and iPad:** opening a score shows What's New once. Page 1 is the languages page: badge, headline, four rows of three language names with the current one in blue, and the three icons (12 languages, MuseScore's music terms, Change it in Settings) fit without clipping in portrait and landscape.
- [ ] **In other languages:** set Settings > Language to German, Japanese and Russian in turn and reopen the notice: the page is translated, that language is the highlighted name, and the headline and icon labels don't clip.
- [ ] **Missed pages:** with `showsPercussion` true the percussion page follows; with `showsScanner` true the scanning page follows that. With both false (anyone who saw the November 27 notice) only the languages page and the list show.
- [ ] **Also in this update:** six items (Parts play the full score, Swing playback, Hear notes as you tap, Lyric verses, Fine, Brass band instruments), then Fixes. Android adds "Crackle in the last measure"; iOS doesn't show it.
- [ ] **Android phone and tablet:** the languages page fits above Next on a 780-dp-tall Galaxy (compact layout), and the globe, music note, sliders, tap, lines and repeat icons draw (no missing-icon warnings in logcat).
- [ ] **Audience:** an install made on or after December 8, 12:00 AM Eastern doesn't see the notice.

## MuseScore 4.7.8 engine (December 7)

Engine change: rebuild the iOS render core and the Android engine before testing.

- [ ] **Hairpins in parts:** in a score with parts, add a crescendo hairpin in the full score,
  open the part (it's there), then undo, add another hairpin and close the score. No crash.
- [ ] **Select a hairpin in a part,** switch to the full score, undo the hairpin there, make
  another edit, and go back to the part. No crash; nothing stale stays selected.
- [ ] **Import** a MusicXML file with hairpins and a rit./accel. line, show a part, and close
  the score. No crash.
- [ ] **Save** a score and open it in desktop MuseScore 4.7.6 and 4.7.7 (and 4.7.8 if installed):
  no warning.
- [ ] **Android:** the same checks after rebuilding `libaria_engine.so`.

## No fix-score pop-up on open (December 7)

Swift-only change: no engine rebuild needed.

- [ ] **Open a score an earlier Aria version saved** (one that used to show "Aria found N issues
  in this score, left by an earlier version of Aria"): it opens straight to the score, with no
  fix sheet. What's New still shows if it's due.
- [ ] **A corrupted score** still shows the "This score has N problems" menu in the corner, and
  its fixes still work.
- [ ] **Android:** the same, after `scripts/link-ios-sources.sh` and a rebuild.

## Tap-to-hear on another part plays the first tap (December 7; IOS-039)

iOS only, Swift-only change: no render-core rebuild needed.

- [ ] **In a score with several instruments** (say tenor sax and trumpet), Edit mode: tap a tenor
  note, then a trumpet note. The trumpet note plays on that first tap, with the trumpet sound.
- [ ] **Go back and forth** between the two parts a few times: every tap plays, with no extra
  delay after the first switch to each part.
- [ ] **A drum part** and a pitched part in the same score: switching between them plays the
  drum on the first tap, and the pitched note with its own sound.
- [ ] **Quick taps** across parts don't leave a note hanging, and pressing Play right after a
  tap starts playback normally.

## Louder playback on Android tablets (December 8; BUG-055)

Engine change: rebuild the Android engine before testing. Needs a real Samsung phone or
tablet: the emulator has no speaker processing.

- [ ] Galaxy tablet, same volume step: play a score in Aria, then the same music (or any song)
      in another app. Aria is about as loud and full as the other app, not thinner and quieter.
- [ ] While Aria plays, `adb shell dumpsys media.audio_flinger`: Aria's track is on the
      `AudioOut_` deep-buffer output, not an `AudioMmapOut` thread, and `dumpsys audio` lists
      Aria's AAudio player with a session id, not `sessionId:-1`. (Both confirmed on a cloud Galaxy
      Tab A9+ on December 8. Samsung's "MySpace" effect still doesn't attach to Aria: known.)
- [ ] The playback cursor stays in time with the sound, including the count-in and after
      pausing and resuming.
- [ ] Tap-to-hear while editing still sounds at once, and playback right after tapping notes
      still sounds normal.
- [ ] Bluetooth headphones: playback and the cursor stay in sync.

## Android crash fixes from Play vitals (December 7; BUG-056)

Engine and bridge changed: rebuild the render core and engine (`build-render-core.sh`,
`build-engine.sh`) before building the app.
- [ ] Android tablet (largest screen available), View and Edit: open a long score and zoom in
      to the maximum (pinch until it stops). No crash. The page shadow is still soft and blurred
      around the page edge, as before, at normal zoom and zoomed in.
- [ ] Android phone: the page shadow and other card shadows (library tiles, panels) look as
      before: soft, rounded, and offset downward.
- [ ] Android 9 device or emulator (API 28): open a score and tap, scroll and pinch. No crash on
      the first touch.
- [ ] Android, Edit: select a note, change the time signature of its bar, then drag over a few
      bars. No crash; the dragged bars are highlighted. Repeat after adding a tuplet on a selected
      rest, and after Undo.
- [ ] Android, Edit, a part view that shows multi-bar rests:
      insert or delete bars before a multi-bar rest, then drag over it and over the bars around
      it. No crash; the selection starts at the first bar of the rest.
- [ ] Android and iPhone, Edit: select a note, More → Transpose score (by interval, then to a
      key), with the full score and with a part shown. No crash, the score transposes, and the
      selection stays on the same bar when it still exists.
- [ ] iPhone/iPad: the same bar-drag and transpose steps (shared engine). Nothing changes there
      except that these crashes can't happen.

## Chord Entry and tool tabs appear in one step on Android (December 7)

Shared Swift changes (`revealActiveNotation` in `ScoreReaderView`, key rows in
`ScoreReaderChordEntry`), Android only, no engine rebuild.
- [ ] Android tablet, Edit: open Chord Entry (Text tab → Chord). The panel and its keys appear
      at once, with no keys stretching in over about a second. Same when closing it.
- [ ] Android phone and tablet, portrait and landscape: open Chord Entry, rotate, open it again.
      All four key rows fill the panel's width with equal keys, the ♭/# divider sits after B,
      and nothing is clipped or overflows after the rotation (the first open after a rotation
      re-measures the width).
- [ ] Android: switch between the tool tabs (Note Entry, Select, Text, Expression, Layout) and
      turn Note Entry on and off: the panel changes at once and nothing slides or stretches.
- [ ] Android: after an edit, a tool change, Next/Previous and a selection on another page, the
      score still scrolls to show the selected bar (it now jumps instead of gliding). Also
      zoomed in, and with the active-notation focus on.
- [ ] iPhone/iPad: the same scroll still glides to the selected bar as before (iOS unchanged).
- [ ] Android tablet, Edit, Layout tab: add a system break on page 2 of a long score (Goldberg).
      After about half a second a spinner with "Updating layout…" shows under the top bar and
      goes away when the page updates. Undo it: the same. Quick edits (notes, Octave) never
      show it. Check one translated language (German) shows its label.

## Faster pitch edits on Android (December 7; BUG-051)

Shared Swift change, no engine rebuild.
- [ ] Android tablet or phone, Edit: select a note, tap Octave up/down and Half step up/down a
      few times. The note, piano highlight and accidental update as before.
- [ ] Android phone (compact panel) and tablet: palette and row durations, Dot, Rest, Tie, Flat,
      Natural, Sharp, Undo/Redo, the arrows, More notes, the voice selector and switching tool
      tabs all light up and act on the selected note, also right after moving the selection.
- [ ] Android, Note Entry: tap Flat, Natural or Sharp before a note, then on a rest or measure,
      then after moving the cursor: each enters or changes the pitch as before.
- [ ] Android with a hardware keyboard, percussion staff selected: the drum shortcut keys still
      add drums; undo and arrow-key shortcuts work.
- [ ] iPad with a hardware keyboard: the same drum shortcut check.

## No crackle in the last measure on Android (December 6; BUG-052)

Engine change: rebuild the Android engine (and the iOS render core) before testing. Needs a
real Android phone or a cloud phone: the emulator's 40 ms audio buffer hides the crackle.

- [ ] Galaxy S25 (or another fast phone): play a score that ends on a sustained chord (Maple
      Leaf Rag, or any piano or string score) to the end. The last measure and the ring-out
      sound clean, with no crackle or dropouts.
- [ ] Same score with the Chord Entry or note preview open, if possible: no crackle at the end.
- [ ] logcat (`adb logcat -s AriaEngine`) while the last measure plays: the "silent tail
      chunk" lines say `persistent=reuse`, not `persistent=reset`.
- [ ] Play from here near the end, loop the last two bars, and play again after it finishes:
      playback restarts normally and the audio matches what was heard before.

## Lyrics verses and footer date (December 6; IOS-067, BUG-053)

Engine change: rebuild the iOS render core and the Android engine before testing.

**Lyrics verses (IOS-067).** The lyrics bar now starts with a Verse stepper (up arrow, "Verse 1",
down arrow).
- [ ] Select the first note of a melody, Text > Lyrics, type "one two three" with spaces. The
      stepper shows Verse 1; up is greyed out.
- [ ] Tap the first note again: the panel shows "one" (verse 1's lyric), not an empty new verse.
- [ ] Tap the down arrow: the stepper shows Verse 2 and the field is empty. Type "uno dos tres":
      the words go on a second line under the same notes, aligned with verse 1.
- [ ] Type a syllable without a space and tap the down or up arrow: the syllable stays on the
      verse it was typed on.
- [ ] Tap another note of the melody: the stepper stays on Verse 2 and typing goes on line 2.
- [ ] With the panel open, tap a note that has a verse-2 word: the field shows that word.
      Switch to Verse 1 and tap another note: the field shows its verse-1 word.
- [ ] On a note with only verse 1, down starts Verse 2; on an empty new verse, down is greyed
      out until something is typed. Up from Verse 2 goes back to verse 1's lyric.
- [ ] Tap an existing verse-2 word on the page: the panel opens on Verse 2 with that word.
- [ ] Close the panel on an empty verse: no empty lyric is left (Review Score Fixes stays quiet
      on reopen). Undo removes the verse-2 words.
- [ ] iPhone (phone layout) and iPad, and Android phone and tablet: the stepper fits beside the
      field and the Extend button, in English, German and Japanese.
- [ ] Save, open in desktop MuseScore 4.7.7 and 4.7.6: verse 2 is on the second line, in the
      default lyric style, and Ctrl+Down from verse 1 reaches it.

**Footer date (BUG-053).** In desktop MuseScore, give a score a footer with `Last updated $M $m`
(Format > Style > Header & Footer), save, and copy it to the device.
- [ ] Open it in Aria: the footer shows the file's date and time (e.g. "2026-12-06 14:05:09"),
      not "YYYY-MM-DD HH:mm:ss". Same on Android.
- [ ] Edit and save in Aria, close and reopen: the footer shows the new save time.
- [ ] Export PDF: the footer in the PDF shows the same date.

## Translated labels on phones (December 6; branch `ios-065-localization`)

On an iPhone, and on an Android phone:

1. Aria in German: open a score. The top bar shows back, the playback pill and "Bearbeiten"
   without overlapping. Open a score with parts: Edit shows a pencil instead of the word.
2. English: the top bar looks as before (pill centered, "Edit").
3. Czech and Russian: the library's sort and view buttons show whole words, no "…".
4. Polish and Spanish: the "Recently Opened" sort label fits.
5. German: Edit → More palette shows "Instrumente ändern"; Repeats shows "Beginn der
   Wiederholung" / "Ende der Wiederholung" whole.
6. Metronome or Playback & Practice in German: "Änderungen werden automatisch übernommen"
   wraps to two lines instead of "…".
7. German: New Score → the composer field reads "Dein Name" (the translated "Your Name").
8. Android: Settings → Language shows a globe icon. Open a score from another app (Files →
   Share → Aria), then change the language: Aria switches language without opening that
   score again.

## Localized labels on tablets (December 4; branch `ios-065-localization`)

Switch Aria to German, then French, Italian and Japanese (Aria's Settings → Language).

1. iPad in portrait (iPad mini if possible): open a score, tap Edit. Every mode tab is whole:
   no "…" and no break inside a word. German "Wieder-/holungen" may break at the hyphen.
2. Same in landscape, and on Android tablet.
3. Open the mixer and Practice: "Reset" / "Mischung zurücksetzen" stays on one line.
4. Select a note and open the Accidentals palette: German "Auflösungs-/zeichen" breaks only at
   the hyphen.
5. Japanese or Korean: the page counter under the score reads "1–2 / 117".
6. In German and Japanese: the Swing row in Playback & Practice (Straight / Swing, the feels
   when holding Swing) and the brass band instruments in New Score are translated.

## Fine, playback swing, part playback and tap-to-hear (December 4; IOS-007, IOS-063, IOS-064, IOS-039)

Engine change: rebuild the iOS render core and the Android engine before testing.

**Fine (IOS-007).** Edit > Repeats has a Fine button after Coda (iPad row and floating palette).
- [ ] Select bar 8 of a 16-bar score, tap Fine: "Fine" appears right-aligned at the end of bar 8.
- [ ] Add D.C. al Fine on bar 16. Play from the start: bars 1–16, then 1–8, and playback stops at
      the end of bar 8.
- [ ] Same with a Segno on bar 3 and D.S. al Fine on bar 16: 1–16, then 3–8, stop.
- [ ] Undo removes the Fine. In a score with parts, the Fine shows in each part.
- [ ] Save, open in desktop MuseScore 4.7.x: the Fine is there and plays the same.

**Swing in Playback & Practice (IOS-063).** Tap the metronome button: under Count-in, a Swing
row with Straight and Swing. Swing plays the score's own swing, or desktop's default (eighths, 60%)
when the score has none. Hold Swing for a menu of feels (eighths or sixteenths at 55/60/66/75%;
"Score's swing" first when the score has its own).
- [ ] Score with straight eighths: Straight is selected. Tap Swing: eighths play long-short.
- [ ] Score with a "Swing" text (or Format > Style swing): Swing is selected on open and playback
      swings as written (e.g. only after the text). Straight plays it all even.
- [ ] Hold Swing, pick Sixteenths 66%: the button shows "16ths · 66%" and sixteenths swing
      everywhere. Hold again: the checkmark is on that feel. "Score's swing" goes back to the score's.
- [ ] Add a Swing text in Edit mode, reopen the panel: Swing is now selected.
- [ ] Close and reopen the score: the choice (and feel) is remembered. Another score is unaffected.
- [ ] The metronome button turns blue only when playback differs from the score (Straight on a
      swung score, Swing on a straight one, or a chosen feel); Reset goes back to the score as written.
- [ ] Changing it during playback takes effect.
- [ ] Export audio / video: plays the score as written; playback afterwards keeps the choice.
- [ ] The score is not marked edited and the saved file is unchanged.
- [ ] Android: holding Swing opens the same menu.

**An open part plays the whole score, other parts muted (IOS-064).** As desktop MuseScore: the
part's own mix starts with every other part muted; each part remembers its mix; the full score
keeps its own.
- [ ] Score with 3+ parts, full score mix untouched. Open part 2 and play: only part 2 is heard.
- [ ] Open the Mixer in the part: every instrument is listed, part 2 first, the others muted.
      Unmute part 1: it plays along. Close and reopen the part: part 1 is still unmuted.
- [ ] Back to the full score: everything plays, with the full score's own mix (e.g. a volume
      change made earlier on the full score is still there, the part's unmutes are not).
- [ ] Open part 3: only part 3 plays (its own default), whatever part 2's mix was.
- [ ] Mixer Reset in a part: back to the part alone. Reset on the full score: all at defaults.
- [ ] Chord symbols in the part play; another part's chord symbols do not.
- [ ] Part playback follows the part's pages (multimeasure rests, repeats, practice speed, loop).
- [ ] Video export of a part: the audio uses the part's mix; the piano keyboard shows the part's notes.
- [ ] Part view with a view transposition: plays and follows correctly.

**Tap a note to hear it (IOS-039).** Edit mode, not in note input.
- [ ] Tap a note: it plays with its instrument's sound (only that note, not the whole chord).
- [ ] Tap a chord symbol: the chord plays, as before. Tap a rest: silence.
- [ ] During playback, tapping a note selects it without a preview sound.
- [ ] Drum staff: tapping a note plays that drum.

## Brass band instruments (December 4)

New in the instrument picker (New Score and Add Instrument): Tenor Horn in Eb, Tenor Trombone
(bass and Bb treble clef), Baritone Horn (bass and Bb treble clef), Tuba in Eb and Tuba in Bb
(each in bass and treble clef). "Contrabass Tuba in Bb" is now listed as "Tuba in Bb".

- [ ] Search "tenor", "baritone", "tuba": each new row shows up, also under Concert Band.
- [ ] Create a score with all of them: each staff gets the right clef and key, and plays back
      with a brass sound.
- [ ] Add one of them to an existing score with Add Instrument.
- [ ] Save, open in desktop MuseScore 4.7.x: the instruments, names and transpositions match.

## Localization of the score workflow (IOS-065)

- [ ] In Aria’s Settings, open Language and select a language different from the system language. Verify that Settings stays open, the labels update immediately, and the selection survives relaunch. Return to System Default and confirm that Aria follows the system’s preferred app language. Repeat on phone and tablet for both platforms.
- [ ] On iPhone, iPad, Android phone and Android tablet, set Aria's preferred language in system settings and reopen Aria. Repeat for Polish, German, French, Spanish (Spain), Italian, Dutch, Swedish, Czech, Japanese, Korean and Russian. Check that French works with France, Belgium and Canada region settings and Dutch works with Belgium. Put an unsupported language first and a supported one second, then test with no supported languages. Verify the preferred supported language and the English fallback.
- [ ] From an empty library, import and open a score. Enter a note, undo it, play the score, and export PDF and editable MuseScore. Confirm the same notation, note names, titles, lyrics, playback and score contents when reopening the same material in English.
- [ ] With a non-English language selected, import one score and then several scores. Check the progress label for both paths. In What's New, check Next, Continue and Skip in the same language.
- [ ] With a free library, check the import review, capacity messages, localized store price, one-time unlock and Restore Purchases. Use the appropriate store sandbox. Verify a supported purchase and the empty-restore path where a sandbox account is available.
- [ ] Check VoiceOver and TalkBack labels, longer buttons and menus in compact layouts and at larger text sizes, and Cyrillic, Japanese and Korean glyphs. Include the score repair count and import slot counts to exercise plural forms.

## Android lyrics with a hardware keyboard (November 28, BUG-019)

Android's keyboard-shortcut hook no longer takes keys while a text field is being edited
(`AriaKeyboard.kt`). Before, the first letter typed into Lyrics on a hardware keyboard closed
the keyboard and every later key did nothing.

1. Android tablet or Chromebook with a keyboard: select a note, Text > Lyrics, type a word,
   Space, another word. Every letter lands, Space moves to the next note, `-` and `_` work.
2. The same with the on-screen keyboard on a phone: unchanged.
3. Leave Lyrics: arrow keys, Delete and letter shortcuts (A–G, N) work again in the score.
4. Other text fields in the reader with a hardware keyboard (tempo text, staff text, score
   title in Score Setup): typing works and the shortcuts don't fire while typing.

## Selection offset while editing (November 25, BUG-043)

- [ ] **iPad and iPhone, zoomed in to about 3x in Edit:** enter notes quickly with the keyboard, then tap and drag notes up and down. The blue highlight stays on its note (never beside it, even for a moment), and the page never shows doubled or shifted notes along a line across it.
- [ ] **Same, scrolling:** with a note selected, scroll and pinch. The note's buttons move with the page. Drag past the top and bottom of the zoomed page: it bounces back smoothly, with no jump.
- [ ] **Note entry follow:** enter notes to the end of a system and onto the next one, zoomed in and at 1x: the page still scrolls to the new note. Undo and Redo move the highlight correctly.
- [ ] **Android (phone and tablet emulator):** enter notes and select while zoomed in: the highlight stays on its note, and note entry still follows onto the next system.

## Pencil crash (November 25, BUG-033)

- [ ] **iPad with Pencil hover (M2 or later):** hold the Pencil just above the score and switch Edit → Annotate → reading several times: no crash.
- [ ] **Pencil double tap** still works in Edit and Annotate, and does nothing while reading.

## Galaxy Tab S7 (November 25, BUG-035 to BUG-037)

Checked on the Tab S7-sized emulator; these need the real Samsung tablet (One UI).

- [ ] **Import:** Import opens Android's file picker (not only My Files). Pick an .mscz from Downloads and from Internal storage: it imports and opens.
- [ ] **My Files:** in My Files, open an .mscz with Aria, and Share › Aria: both import. If Import still opens My Files, pick a score there: it imports, or an "Import Failed" message says why (never nothing).
- [ ] **Instruments sheet, landscape and portrait:** Edit › More › Add/Remove Instrument with 8+ instruments, keyboard up (tap Search) and down, with Samsung's taskbar showing: Close and Done stay visible, the In Score list scrolls to the last Remove button, and the Remove confirmation's buttons are fully on screen.
- [ ] **Larger screen zoom** (Settings › Display › Screen zoom, highest): repeat the instruments check.
- [ ] **Library header in landscape (BUG-038):** Scan, Import and + are full width with their labels; a long setlist name truncates before the buttons.
- [ ] **Scan with Camera:** the document scanner opens. If it doesn't within 15 s, the Samsung Camera app opens instead, and the photo is scanned. Note the Google Play services version if the scanner never opens.

## Score fixes (November 25, BUG-032)

- [ ] **Desktop score with a hyphen typed into a lyric** ("glo-"): opening it shows no Review Score Fixes sheet.
- [ ] **Older Aria score with empty lyrics:** the sheet appears; tap Not Now, close and reopen: it does not appear again.
- [ ] **Fix some, skip some:** with two issues, fix one and uncheck the other; reopen: no sheet.
- [ ] **Android:** same three checks after rebuilding `libaria_engine.so`.

## Share to Aria and ScoreScanner (needs a device build)

- [ ] **Photos → Share → Aria** with a picture of a lead sheet: Aria opens on its own and scans it.
  If it only says "Saved. Open Aria to scan it.", open Aria: the scan starts. (Passed in the
  simulator.)
- [ ] **Files → a PDF → Share → Aria**, and **Mail/Safari PDF → Share → Aria**: the PDF is scanned.
- [ ] **Files → a PDF → Open in Aria** (long-press → Share, or the app row): scanned, not "Unsupported
  File". Score files (.mscz, .musicxml) still import as before.
- [ ] **Score open in Aria, then share a page:** the score closes and the scan starts.
- [ ] **Free library full:** sharing shows the paywall; after unlocking, the shared file is scanned.
- [ ] **iPad drag:** drag a PDF or picture from Files onto the library: it scans.
- [ ] **ScoreScanner:** Photos → Share → ScoreScanner opens its New Scan sheet with the page; a PDF
  from Files does the same. (Picture passed in the simulator.)

## Tablet top bar with parts (December 18, iOS and Android; BUG-070)

- [ ] **Small Android tablet, upright, and an iPad mini, upright.** Open a score that has parts. Parts, Play, Share and Edit
  don't overlap in View or Edit mode, and the Parts button still opens its panel.
- [ ] **Larger tablets and iPads** look as before: playback centered, "Parts" spelled out.

## Open Source Licenses

- [ ] **License texts (iOS and Android).** Settings → Open Source Licenses: open the GPL, "Code inside Qt" (the longest)
  and one font, scroll to the end and go back. Check dark mode and the links to GitHub and Qt.

## Tempo Ramp

- [ ] **No gap between speeds (iOS and Android).** Start a ramp, for example 70% to 100%,
  +5% every loop. Each new pass should follow straight on at the new speed, with no stop,
  pause or cut-off. The pill's loop number and speed, and the bar highlight, should change
  as the new pass starts. Also try a short loop of about one bar.
- [ ] **Pause, Stop and seek during a gap-free ramp.** Pause just before the loop end and
  resume. Stop, then Play. Scrub inside the loop. The speed should continue from the pass
  you heard, and the highlight should stay on the right bar.
- [ ] **Ordinary loops and playback unchanged.** Plain looping with no ramp, and normal
  playback, should sound and highlight as before.
- [ ] **Restart timeout.** Force a playback action to stay busy for at least 10 seconds
  during a ramp restart. The ramp should end, restore the previous speed and allow count-in
  on the next Play. Normal Start Ramp after Play and count-in after Stop passed on iPad.
- [ ] **Seek inside the loop.** On iPhone Duo, scrub backwards within a running ramp.
  The loop count should stay the same.
- [ ] **Practice speed 110%:** open Tempo Ramp: Start Ramp is enabled (target 115%).
- [ ] **Scrub near the end.** On iPhone Duo, scrub from the loop's last bar to its first,
  then seek to the last quarter while looping. The loop count should stay the same.
  The second case failed in a focused Swift check (BUG-018).
