# To test

Remaining device checks. Remove an item once it passes. Confirmed failures are tracked in
[MuseReaderiOS/FEATURE_REQUESTS_AND_BUGS.md](MuseReaderiOS/FEATURE_REQUESTS_AND_BUGS.md).

November 18 release handoff: [current results](promo/scan-import/RELEASE_STATUS.md).
Both platforms pin ScannerCore 0.1.19. Version labels below identify when a fixture
was added, not the current pin. Owner-reported general iPhone scanning/first use,
iPhone Simulator editing/playback, build-24 cloud 12-page open/save/reopen and
build-25 phone/tablet emulator tests passed. Those passes do not establish every
individual fixture below. Physical Android camera quality, physical iPad/stylus,
release legal-screen access and billing/account checks remain unverified.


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

## Drum pad preview plays the drum you tapped (November 28)

- [ ] **Add to beat:** on a drum staff, enter a hi-hat, then Add (or long-press) Bass Drum: you hear the kick, not the hi-hat again. Same with Shift + a drum key on an iPad keyboard.
- [ ] **Plain taps and Select mode:** tapping pads in note input, and tapping a pad with a drum note selected, still plays that drum, with no piano sound and no delay.
- [ ] **Android:** the same Add to beat check plays the added drum.

## Drum keys, "Add to beat" on iPad, library + in portrait (November 28)

- [ ] **Drum keys (iPad with a keyboard):** on a drum staff, press a drum's shortcut letter (the badge on its pad, e.g. the Rock Groove kit's snare and kick): that drum enters at the cursor and the cursor moves on, exactly like tapping the pad. With a drum note selected and note input off, the key behaves like a pad tap in Select mode.
- [ ] **Shift + drum key:** adds that drum to the current beat (in its own kit voice), like Add to beat or a long press. Shift + letter does nothing extra on pitched staves.
- [ ] **Drum keys win on drum staves only:** on a drum staff a drum's letter enters the drum even if the app uses it elsewhere (A–G pitches, S slur, N note input). Letters no drum uses keep their usual meaning. On a pitched staff in the same score, A–G enter pitches and S/N work as before.
- [ ] **Shortcut list:** hold ⌘ on a drum staff: the list shows "Enter Snare", "Add Snare to Beat" and so on for the kit's keys.
- [ ] **Switching staves:** move between a drum staff and a piano staff: the keys follow the active staff each time.
- [ ] **Android tablet with a keyboard:** the same drum keys and Shift + key work, and still follow the staff after switching.
- [ ] **iPad Add key label:** on a drum staff the bottom-row key and the floating palette's key read "Add to beat" in full, no truncation, in portrait and landscape.
- [ ] **Library + in portrait:** on an 11-inch iPad and an iPad mini in portrait (and on any iPad with Display Zoom set to Larger Text), the library header shows the title on its own row with search, Scan, Import and New Score (+) all visible below it. In landscape and on a 13-inch iPad the header stays on one row as before. Also check a setlist's header (Add, Edit, Share, More).

## Android: full-opacity views no longer draw through an extra GPU layer (November 28)

skip-ui patch (`Aria/Vendor/skip-ui/ARIA_PATCHES.md`, Opacity): `.opacity(1)` draws directly
and `.opacity(0)` draws nothing; values in between are unchanged. Affects every Android screen.

1. Android, edit mode: disabled buttons (undo with nothing to undo, arrows at the score's
   end) still look dimmed; enabled ones look exactly as before.
2. Android: fades still look smooth: the count-in number, sheet and panel transitions, the
   selection command bubble appearing and leaving, the Library's loading states.
3. Android: things that are hidden with `opacity(0)` but still tappable keep working (e.g.
   the page-gesture areas, invisible hit targets in the reader).
4. Android, light and dark: compare a few screens (Library, reader, edit mode, settings)
   against the previous build; nothing should look different.

## Android edit controls no longer flash grey after each note (November 28)

Android now dims the palette, keyboard, undo/redo, arrows, Done and the top-bar edit buttons
only when an edit runs longer than 200 ms (`showsEditingBusyLook` in `ScoreReaderState.swift`).
Before, every note tap showed them disabled for about one frame. iOS is unchanged.

1. Android, edit mode: enter 10 quick notes from the palette and the piano keyboard. The
   controls stay at full colour between notes; every note lands; undo/redo work right after.
2. Android: run a slow edit (transpose a long score, or Respell on many bars). After about
   0.2 s the controls dim and can't be tapped, then come back when it finishes.
3. Android: tap Done right after a note. If it doesn't leave edit mode on the first tap, tap
   again (a tap during a running edit is ignored, as before).
4. Android: after notes, a save failure banner's Retry Save button, the corruption menu and
   the page/selection display still update as before (nothing stays stale until the next tap).
5. iPhone and iPad: note entry looks and behaves exactly as before.

## Faster Android edit screen: shape shadows (November 27)

Android draws card, panel, page and key shadows from their outline instead of re-drawing and
blurring the whole view (`IOS_CHANGES.md` #148). On a cloud Galaxy A35 each note tap does
about 38% less UI work. iOS is unchanged (each call site is the old `.shadow`).

- [ ] **Android phone, look:** in edit mode the page, the note-entry panel's top edge, the top-bar islands and the black keys still show soft shadows, the same as the last release.
- [ ] **Android tablet:** the editing deck, the iPad-style note-entry panel and the toolbar chrome have their shadows, with no hard edges or clipping.
- [ ] **Android, feel:** on the Moto or another budget phone, rapid note entry and selection feel quicker than 1.5.1 (33). Nothing is dropped, and Undo still steps back one note at a time.
- [ ] **iOS:** a quick look at the edit screen: shadows unchanged.

## Android: page drawn early, unchanged buttons reused (November 27, second pass)

Android only (`IOS_CHANGES.md` #150). The edited page's picture is now made as soon as the
engine finishes it, and note-entry buttons that didn't change are no longer rebuilt on each
note. iOS is unchanged: both helpers do nothing there.

- [ ] **Android, note entry:** enter notes with every note length, dot, sharp, flat, natural,
  tie, rest and chord mode. The highlighted buttons always match the selected note, and
  greyed-out buttons come back when they should.
- [ ] **Android, drum staff:** the Add key and its neighbours work and update as before.
- [ ] **Android, More notes row:** open and close it with the arrow; its buttons work.
- [ ] **Android, bottom bar:** Note, Select, Text, Repeats, Expr, Layout and More highlight
  the right tool when switching, and while editing.
- [ ] **Android, zoom and turn pages while editing:** pinch-zoom right after entering a note,
  and turn pages during editing. The page is never blurry, wrong-sized or an older version.
- [ ] **Android, fast typing:** enter notes quickly for 20 seconds. No old page flashes over a
  newer one, and the selection highlight lands on the right note.
- [ ] **Android, two scores in a row:** edit one score, close it, open another and edit:
  the buttons act on the new score.
- [ ] **iOS:** a quick look at note entry and the mode bar: unchanged.

## Autosave skips re-laying out the open score (November 27)

Autosave no longer lays out the score being edited again before writing it, and the first
edit after an autosave no longer re-lays out the whole score (`IOS_CHANGES.md` #149). With
the other Android fixes, a note tap reaches the screen about 30% sooner on a Galaxy A35.

- [ ] **iOS and Android:** in a long score (Goldberg), enter notes steadily for a minute,
  through a few autosaves. Typing never stalls for seconds, and nothing is lost.
- [ ] **Both:** close and reopen the score: every edit is there. Open the saved file in
  desktop MuseScore 4.7.7 and 4.7.6: no changes on open, and parts look right.
- [ ] **Both, parts:** in a score with parts, edit the full score, wait for an autosave,
  then open a part: it shows the edits.
- [ ] **Both, transposing view:** with concert pitch off in a transposing score, edit, let it
  autosave, reopen: correct.

## Remove key and time signatures (November 27)

Tapping a key or time signature in edit mode shows Edit and Remove (`IOS_CHANGES.md` #147).
Native test `key and time signatures can be removed` passes on the host build.

- [ ] **Key change:** in a score with several instruments and a key change, tap the change on any staff, tap Remove: the change goes on every staff and the bars after it are in the earlier key. Undo brings it back on every staff.
- [ ] **Repeated / courtesy key signature:** tap the key signature at the start of a later system (or the courtesy one at the end of the line before a change), Remove: the key change it repeats is removed.
- [ ] **Opening key:** tap the first bar's key signature, Remove: the score is in C major (a B♭ clarinet part shows D major). Undo restores it.
- [ ] **Time change:** tap a mid-score time signature, Remove: the music is re-barred in the earlier time signature. Undo restores it.
- [ ] **Opening time signature:** tap it: only Edit shows, no Remove.
- [ ] **Pill position:** the Edit / Remove pill sits beside the signature and stays on screen near the right edge, on iPhone and iPad.
- [ ] **Save and open in desktop MuseScore 4.7:** after removing a key and a time change, the file opens unchanged.
- [ ] **Android:** the same checks after rebuilding `libaria_engine` (engine behaviour changed).

## Selection and taps line up on narrow Android phones (November 26)

Fix for the Samsung/OnePlus report (`IOS_CHANGES.md` #144). Passed in Firebase Test Lab on
real Galaxy S24, S22 and A16 (`EditingPanelsScreenshotTest#selectionOverlay`).

- [ ] **Samsung or OnePlus phone:** in edit mode, tap a note: the blue selection covers the note exactly, not above it. Tap a staff line in Note mode: the note lands on that line. Try an A4 score and a US Letter score.
- [ ] **Pixel/Moto-width phone with a US Letter score:** the same checks (Letter pages were affected on phones up to about 433 dp wide).
- [ ] **Display size:** with Settings → Display size set larger, the same checks.
- [ ] **iPhone (small, e.g. SE or mini):** edit mode looks and behaves as before (iOS code is unchanged).
- [ ] **"Editing weirdness" message (Android):** on a Samsung/OnePlus phone that had the app before November 27, updating and opening the library shows the message once, with a Done button, and never again. It waits for the early supporter message if that shows first. A 411 dp phone (Pixel, Moto), a tablet, and an install made on or after November 27 don't show it. Emulator shortcut: `adb shell wm density 480` before the first launch (`wm density reset` after).

## What's New for November 27 (notice version 7)

To force it on a test install, set `UpdateNotice.seenVersion` to 5 and `UpdateNotice.v7.isExistingInstall` to true in the app's defaults (add `UpdateNotice.v7.showsScanner` true for the scanning page), then open a score.

- [ ] **iPhone and iPad:** opening a score shows What's New once. Page 1 is Percussion Editing: the badge, headline, two rows of real drum kit pads (Snare highlighted) with noteheads on their lines, the "essentials first" caption, and the three icons (Drum kits and more, Add to beat, Sounds as you tap) fit without clipping in portrait and landscape. The pads can't be tapped.
- [ ] **Scanning page:** with `showsScanner` true, the scanning page follows the percussion page; with it false (anyone who saw the November 18 notice, or installed after November 18) it doesn't.
- [ ] **Also in this update:** Fonts item, then Fixes. iPad lists Apple Pencil first; iPhone doesn't show it. Android shows the four Android fixes (import, camera, sheets, library header) and no Apple Pencil.
- [ ] **Samsung phone (360 dp, default display size):** the percussion page shows the three icon labels and "Edit a percussion part and tap a beat to start." above the page dots without scrolling. A Pixel/Moto-size phone shows the full-size layout.
- [ ] **Android phone and tablet:** the percussion page draws its pads and the drum, shift and waveform icons (no missing-icon warnings in logcat).
- [ ] **Audience:** an install made on or after November 27, 12:00 AM Eastern doesn't see the notice.

## Drum pad on bar 1 of a fresh drum part (November 26)

- [ ] **iPhone/iPad and Android:** open a score with several instruments including drums, open the drum part for the first time, turn on note input and tap empty space in bar 1 (not the rest), then tap Snare: it enters at the start of bar 1, with no "Tap a place on the percussion staff" error. Repeat with a later bar, and with Select mode (tap the bar first, then the pad).

## Undo after opening a part (November 26, BUG-045)

- [ ] **iPhone/iPad and Android:** edit a score, then open one of its parts for the first time: Undo is greyed out, and the edit is still there in the full score and the part. Make a new edit: Undo works again. Switch to the full score and back to that part: Undo stays available.
- [ ] **Exporting parts** to PDF also turns off Undo for the edits made before the export; edits made afterwards can be undone.

## Selection offset while editing (November 25, BUG-043)

- [ ] **iPad and iPhone, zoomed in to about 3x in Edit:** enter notes quickly with the keyboard, then tap and drag notes up and down. The blue highlight stays on its note (never beside it, even for a moment), and the page never shows doubled or shifted notes along a line across it.
- [ ] **Same, scrolling:** with a note selected, scroll and pinch. The note's buttons move with the page. Drag past the top and bottom of the zoomed page: it bounces back smoothly, with no jump.
- [ ] **Note entry follow:** enter notes to the end of a system and onto the next one, zoomed in and at 1x: the page still scrolls to the new note. Undo and Redo move the highlight correctly.
- [ ] **Android (phone and tablet emulator):** enter notes and select while zoomed in: the highlight stays on its note, and note entry still follows onto the next system.

## Drum pad entry (November 25–26)

Use a drum-kit score (the Rock Groove demo in `promo/percussion-entry/`, or New Score › Rock Band). The steps below apply on iOS and Android unless marked.

- [ ] **iPhone, portrait and landscape:** Edit, tap a rest in the drum staff: the piano keyboard is replaced by the drum pad at the same height. A full kit shows two rows that scroll sideways, fading at the right edge.
- [ ] **iPad:** the same, with taller pads and shortcut letters; the Half step/Octave controls are gone on drum staves.
- [ ] **Kit sections:** a standard kit (Rock Band, Jazz Combo, the Rock Groove demo) shows Essential Drums (Bass Drum, Snare, Closed, Open and Pedal Hi-Hat, High Tom, mid tom, floor tom, Crash, Ride) and Additional Percussion (Bass Drum 2, Side Stick/Cross-stick, Splash, Crash 2, Ride Bell, China, the other toms, Cowbell, the rest). Additional is closed by default and the choice is remembered. iPad: headings with Show more/Show less, tall pads with a shortcut badge, strip 160 pt tall. Phone portrait: the same headings as iPad (without the descriptions), one row of tall pads while folded, and Show more/Show less; open, both rows use the smaller pads. Add to beat sits at the right end of its row, with tie, rest, tuplet and delete to its left. Phone landscape: no headings; folded, the essentials fill both rows with a "More" chip; open, essentials on top and extras below with "Less". "Bass Drum 1" and "Acoustic Snare" show as "Bass Drum" and "Snare".
- [ ] **Other percussion keeps desktop's order:** snare drum (one row of tall pads), marching tenors, concert percussion, and a kit rearranged in desktop's percussion panel show desktop's order with no headings or sections; on iPad they look right at the taller 160 pt strip.
- [ ] **Entering drums:** tap Snare, Kick, Closed Hi-Hat in turn: each enters at the cursor on its own line, with the right notehead. Kick and pedal hi-hat go to voice 2 (stems down), the others to voice 1. The cursor moves on after each.
- [ ] **Cursor:** single taps move forward one beat at a time to the end of the bar and into the next; no extra bars are appended and no beat is entered twice.
- [ ] **Fast taps:** tap one pad four times quickly: four notes, one per beat.
- [ ] **Select mode, other voice:** leave note input, select a hi-hat, tap Bass Drum: the kick goes under that hi-hat on the same beat (voice 2, stem down), the hi-hat stays, note input turns on in V2, and the next pad tap enters on the following beat.
- [ ] **Select mode, same voice:** select a hi-hat, tap Ride: that hi-hat becomes a ride (other drums on the beat stay), note input turns on, and the next taps continue from the following beat.
- [ ] **Add key (phone and iPad):** on a drum staff the sharp/flat/natural buttons and the Chord toggle are replaced by "Add to beat" (iPad: "Add to beat" in the bottom row and the floating palette). Pitched staves look exactly as before.
- [ ] **Add once:** select a hi-hat, tap Add, tap Snare: the snare goes on the hi-hat's beat, the key turns off, and the next pad tap enters on the following beat.
- [ ] **Add locked:** double-tap Add (caps-lock icon, "Adding"): every pad tap stacks on the current beat until Add is tapped again. Pads show a small "+" while Add is on.
- [ ] **Long press:** hold a pad for half a second: that drum is added to the current beat; a normal tap still enters and moves on.
- [ ] **Scrolling:** drag sideways across the pads: the strip scrolls and no note is entered.
- [ ] **Drum sound:** tapping a pad plays that drum (bass drum, snare, hi-hat), not a piano note.
- [ ] **No automatic chord mode:** selecting a beat with several drums (hi-hat + snare) does not light anything on a drum staff.
- [ ] **Add and Undo:** select a hi-hat, tap Add, tap Bass Drum: hi-hat stem up in voice 1, kick stem down in voice 2 on the same beat. One Undo removes the kick only.
- [ ] **Last beat of the score:** enter drums up to the final beat, then add a kick to that beat with Add: no extra bar appears unless the cursor moves past the end, and the next tap continues correctly.
- [ ] **Staff taps:** in note input, tap a drum's line on the staff: the preview shows that drum's notehead, and the note enters on that line (the chosen pad's drum if it sits on that line, otherwise the line's first drum).
- [ ] **Rests and durations:** rest entry, dots and duration changes work on the drum staff.
- [ ] **Small kits:** a snare-drum or triangle staff shows one row of tall pads instead.
- [ ] **Pitched staves are unchanged:** the piano keyboard, Half step and Octave still show and work on a treble staff in the same score.
- [ ] **Desktop MuseScore 4.7.6/4.7.7:** a score saved after drum entry opens with the same drums, voices and noteheads.
- [ ] **Android phone (Pixel):** pads replace the keyboard, Add to beat replaces the accidental and chord controls, and drum taps play the drum sound. Checked on the Pixel 10 Pro emulator; needs a real phone.
- [ ] **Android tablet:** two-row layout with shortcut letters in portrait and landscape; hold-to-add and sideways scrolling (not confirmed on the Medium Tablet emulator, whose graphics hung).
- Known gaps: pressing several pads at once isn't supported (use Add or a long press); hearing a chord plays only the voice-1 drums; a fast burst of taps that starts in Select mode can lose one tap while note input turns on (accepted for now).

## Pencil crash (November 25, BUG-033)

- [ ] **iPad with Pencil hover (M2 or later):** hold the Pencil just above the score and switch Edit → Annotate → reading several times: no crash.
- [ ] **Pencil double tap** still works in Edit and Annotate, and does nothing while reading.

## Android launch after an update (November 25)

- [ ] **Moto (sideload release build):** install this build, open a score and play it. Then install the next build over it (any later version): the library appears and the first score opens without the usual pause, and playback sounds normal.
- [ ] **Play vitals, two weeks after the release:** slow cold starts should no longer spike on release days (was up to about 5%).

## Time signature over a tuplet (November 25, BUG-034)

- [ ] **iPhone/iPad and Android:** in 4/4, end a bar with an eighth triplet of an eighth and a quarter (F, G). Change that bar to 7/8: the G is split by the barline, in a triplet in each bar, tied. Then change it to 3/4 and back to 4/4: no freeze, and the app stays open.
- [ ] **Desktop MuseScore 4.7.6/4.7.7:** the saved 7/8 file opens with the same triplets and ties.

## Setlist rename (November 25, BUG-039)

- [ ] **iPhone and iPad:** hold a setlist › Rename Setlist, type a new name, tap Rename: the sidebar and the setlist's title show the new name. Cancel leaves it unchanged, and Rename again starts from the current name.
- [ ] **Android:** the same on the phone and tablet.

## Galaxy Tab S7 (November 25, BUG-035 to BUG-037)

Checked on the Tab S7-sized emulator; these need the real Samsung tablet (One UI).

- [ ] **Import:** Import opens Android's file picker (not only My Files). Pick an .mscz from Downloads and from Internal storage: it imports and opens.
- [ ] **My Files:** in My Files, open an .mscz with Aria, and Share › Aria: both import. If Import still opens My Files, pick a score there: it imports, or an "Import Failed" message says why (never nothing).
- [ ] **Instruments sheet, landscape and portrait:** Edit › More › Add/Remove Instrument with 8+ instruments, keyboard up (tap Search) and down, with Samsung's taskbar showing: Close and Done stay visible, the In Score list scrolls to the last Remove button, and the Remove confirmation's buttons are fully on screen.
- [ ] **Larger screen zoom** (Settings › Display › Screen zoom, highest): repeat the instruments check.
- [ ] **Library header in landscape (BUG-038):** Scan, Import and + are full width with their labels; a long setlist name truncates before the buttons.
- [ ] **Scan with Camera:** the document scanner opens. If it doesn't within 15 s, the Samsung Camera app opens instead, and the photo is scanned. Note the Google Play services version if the scanner never opens.

## Stand-in fonts (November 25, IOS-044)

- [ ] **Android:** open a score in Arial, Times New Roman or Calibri: text keeps its width and line breaks.
- [ ] **iPhone/iPad and Android:** a title in Arial Black is drawn heavy (Archivo Black), not in the thin system font. *iPhone simulator passed November 25 (Calibri, Cambria and Times New Roman stand-ins also looked right); iPad and Android still to check.*
- [ ] **Save and open on desktop MuseScore:** the original font names and look are unchanged.
- [ ] **Open Source screen** lists the Liberation, Carlito, Caladea and Archivo Black fonts. *iPhone simulator passed November 25; Android still to check.*

## Score fixes (November 25, BUG-032)

- [ ] **Desktop score with a hyphen typed into a lyric** ("glo-"): opening it shows no Review Score Fixes sheet.
- [ ] **Older Aria score with empty lyrics:** the sheet appears; tap Not Now, close and reopen: it does not appear again.
- [ ] **Fix some, skip some:** with two issues, fix one and uncheck the other; reopen: no sheet.
- [ ] **Android:** same three checks after rebuilding `libaria_engine.so`.

## MuseScore 4.7.7 engine (November 21)

- [ ] **New Score → Big Band** (and Jazz Combo, Bluegrass Band): enter bass notes and play.
  The bass is a plucked double bass, not silent and not a piano.
- [ ] **Add instrument:** Double Bass (plucked) and Acoustic Bass Guitar are in the list and play.
- [ ] **Euphonium:** B♭1 is not marked out of range.
- [ ] **Save** a score and open it in desktop MuseScore 4.7.6: no warning.
- [ ] **Android:** launch the build with the new `libaria_engine.so`, open a score, play and save.

Host checks against desktop 4.7.6 are unchanged on every score (IOS_CHANGES #134).

## iOS loop-highlight release (November 19, BUG-031)

Owner confirmed the fix on iPad (November 21). One check remains:

- [ ] On iPhone, in View mode, hold a bar at a page edge, drag across bars and lift off:
  the page doesn't turn, and normal page swipes still work after dismissing the selection.

## Scanned tuplets (ScannerCore 0.1.17)

- [ ] **Fresh scan of Indian Summer:** bars 4 and 18 retain their triplets; a missed note's time is an invisible rest.
- [ ] **Fresh scan of sheet026:** bar 28 stays plain eighths E E.
- [ ] **Fresh scan of Chopin Fantaisie-Impromptu:** playback improves without missing recognised notes. Desktop validation: 17 to 5 stretched bars out of 70; five problem bars remain.
- [ ] **Open and play another scanned lead sheet:** no new import or playback regression.

Historical 0.1.17 validation: 116 tests passed; 720 outputs compared, no notes/bars lost and no file worse on stretched bars. Release 0.1.19 later passed 157 unit tests. Bridge's misread duplets remain unresolved. These specific phone fixtures are still pending.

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

## Lyrics and "DM" chords (ScannerCore 0.1.9)

- [ ] **Scan a song with lyrics** (one verse and two verses): each syllable under its note, hyphens and extender
  lines as printed. (Checked on Smiles, "Let It Be" and Real Book ballads with the scanner on the Mac.)
- [ ] **Scan an instrumental lead sheet:** no lyrics appear.
- [ ] **A chart with "DM" or "DM6"** plays them as major chords.

## Slash bars (ScannerCore 0.1.8)

- [ ] **Scan a lead sheet with a slash-filled solo section** and press Play: the bars show as slashes, silent,
  chords still play. (Checked on a MuseScore lead sheet's solo section, bars 44-57.)
- [ ] **Scan a lead sheet with melody on the middle line (repeated B's)**: the notes stay notes.

## Scanned parts play with their instruments (ScannerCore 0.1.7)

- [ ] **Scan a string quartet or choir page and press Play:** each part sounds like its instrument or voice, not
  piano. (Instruments checked in the simulator.)
- [ ] **A page with "Clarinet in B♭" or "Horn in F":** plays at the right concert pitch.

## Scanned part names and lead-sheet clean-ups (ScannerCore 0.1.6)

- [ ] **Scan a string quartet, choir or voice-and-piano page:** the printed part names appear beside the first
  line and the short names ("Vln. I") on later lines. (Passed in the simulator with a generated quartet.)
- [ ] **Scan a lead sheet:** no part name shows, no "pp"/"p" appears under chord names, and no line plays an
  octave low.

## Scanned 1st/2nd endings (ScannerCore 0.1.5)

- [ ] **Scan a lead sheet with 1st and 2nd endings** and play it: the 1st ending plays once, it
  jumps back, and the second time through it goes to the 2nd ending. The brackets cover the same
  bars as on the page. (Passed in the simulator with "Smiles".)

## Scan progress sheet (iOS 27+)

- [ ] **One image.** Library → Scan → a photo of a lead sheet: the sheet shows one page segment
  and three stages (in plain words) that tick through in order, a running timer, and Cancel.
  The finished score opens in View mode.
- [ ] **Multi-page PDF.** Scan a 4-page PDF from Files: four page segments fill one by one, and
  progress never steps backwards while the next page's notes are read during this page's
  chords. A long PDF shows a single bar instead of segments.
- [ ] **Local recognition failure.** An unreadable/blank image gives a useful error;
  dismissing it releases the free-library slot and another scan can start. Aria uses
  bundled local readers; the former Apple cloud-throttling scenario is obsolete.
- [ ] **Cancel** mid-scan returns to the library with nothing added and the slot freed.

## Time signatures

- [ ] **Same time signature again.** In a 4/4 score, select a later bar and add 4/4: it
  is added (a restatement). Add common time after 4/4, and 4/4 after common time: both
  are added. The file opens the same in desktop MuseScore.

## Tempo as BPM

- [ ] **Playback & Practice:** under the percentage, the BPM shows the written tempo ×
  speed (120 BPM score at 70% → 84 BPM) and follows the slider while dragging. With a loop
  it uses the loop's first bar; otherwise the bar at the playback position. After editing
  a tempo marking, reopening the panel shows the new BPM. Scores with no tempo marking show
  desktop's default (120 BPM).
- [ ] **100% snap (device only, the simulator has no haptics):** dragging the Practice speed
  slider near 100% (96–104%) snaps to 100% with one firm tap; dragging through again taps
  again; other values still move in 5% steps. Android too.
- [ ] **Tempo Ramp:** the summary reads "84 → 120 BPM over about 1 min 14 sec" (start
  and target BPM); with no known tempo it falls back to "Reaches 100% in about …".
- [ ] **Android ramp summary arrow:** the arrow between the two BPM numbers sits centred on
  the text, not low (drawn as the arrow.right icon on Android).
- [ ] **Android:** both sheets keep a steady height with the extra line.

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

## Playback & Practice

- [ ] **Listen at 50% and 150%.** Pitch should sound unchanged. The render-core test
  already verifies identical sounding MIDI pitches and scaled timing across a tempo change.
- [ ] **Metronome at 70%.** Listen for clicks aligned with the slower beat.
- [ ] **Tempo Ramp every 2 repeats.** Set 70% to 100% with +5% every 2 repeats.
  Check that the sheet shows the estimated time to reach 100%. Listen for two passes
  at each speed before the increase, with loop 13 starting at 100%.
