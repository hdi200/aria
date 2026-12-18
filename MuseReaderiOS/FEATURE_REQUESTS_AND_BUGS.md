# Aria feature requests and bugs

The shared backlog for Aria on iOS, iPadOS, and Android. Use [GitHub Issues](https://github.com/hdi200/aria/issues) for reports and discussion, and [TO_TEST.md](../TO_TEST.md) for device verification. Open items come first, sorted by priority; finished, deferred and closed items are under [Done and closed](#done-and-closed). Investigation notes from before December 3, 2026 are in this file's git history.

## What to work on next

1. **Chord-symbol sizing (IOS-060).** Increase chord labels without zooming the whole page.
2. **Android tablet controls (IOS-046, IOS-047).** Improve piano key height and let users choose where note-entry controls appear.
3. **Notation and lyric follow-ups.** Chord and lyric entry (IOS-022–026, IOS-055–056), playable ritardando and accelerando (IOS-050), and a multimeasure-rest toggle (IOS-009).

### Verify on a device

Items with the status `Needs device QA` below, plus reports that need a device to reproduce. The most pressing:

- **Android:** the bottom of the tablet Edit panel above the navigation buttons (BUG-063), opening a score from Files by Google or Google Drive on a Pixel 6a (BUG-062, with IOS-061), whole-score blur (BUG-050), and octave-switch lag (BUG-051).
- **iPhone:** Verify the screen stays on during playback and locks normally afterward (BUG-021).
- **Both:** Fine (IOS-007), playback swing (IOS-063), part playback (IOS-064) and tap-to-hear (IOS-039), built December 4.
- **Both:** Lyrics verses (IOS-067), the footer last-updated date (BUG-053) and lowercase chord editing (BUG-054), built December 6.
- Scan-to-edit is shipped and under maintenance. Playback & Practice, Mixer Solo, and desktop font fallbacks already exist; track only specific gaps.

## How to add an item

Add a row to the open table that fits, with a short title and enough context to understand the user need or failure. Keep existing IDs. Use the next `IOS-###` for a feature request (on any platform, despite the prefix) or `BUG-###` for a bug. Link existing GitHub reports or reviews rather than copying the discussion.

- **Platform:** `Both`, `iOS` or `Android`: where the request applies, or where the bug shows. Most of the app is shared, so `Both` is the default.
- **Notes:** one or two sentences and links: what's left, what it depends on, where it came from. Step-by-step investigation goes in the commit, `MuseReaderAndroid/IOS_CHANGES.md` or `TO_TEST.md`.
- **When an item is finished, deferred or closed,** move its row to [Done and closed](#done-and-closed).

Statuses:

- `Proposed`, `Planned`, `In progress`: feature work.
- `Investigating`: reproduction or diagnosis is pending. `Confirmed`: reproduced, fix not started.
- `Needs device QA`: built or fixed, and only a device or listening check is left. Stays in the open tables.
- `Implemented` or `Fixed`: change exists in code; note any remaining optional QA.
- `Done` or `Shipped`: completed or released.
- `Deferred`, `Declined`, `Not reproduced`: no active work.

Priorities:

- `High`: important or time-sensitive
- `Medium`: valuable, but not urgent
- `Low`: useful enhancement

## Open feature requests

| ID | Feature request | User need | Platform | Priority | Status | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| IOS-007 | Add Fine | Mark where a D.C./D.S. al Fine ending stops. | Both | High | Needs device QA | December 4, 2026: Repeats has a Fine button (engine marker, as desktop's palette). Check that D.C. and D.S. al Fine stop there, in parts and in desktop MuseScore (TO_TEST.md). |
| IOS-039 | Tap a note to hear it | Hear a note's pitch by tapping it, without starting playback. | Both | High | Needs device QA | December 4, 2026: tapping a note in Edit mode plays it with its instrument's sound, as desktop does on click (`auditionTappedSelection`); not during playback. View mode taps are unchanged (page turns). Test in TO_TEST.md. |
| IOS-060 | Adjust chord-symbol size in the score | Make chord labels legible on a stand without zooming the whole page. | Both | High | Proposed | [Brazil App Store feedback](https://apps.apple.com/br/app/aria-music-notation-editor/id6779437781). Score-level size is distinct from the size of the Chord Entry preview. |
| IOS-061 | Verify Google Drive .mscz handoff on Android | Open an existing Drive score directly in Aria. | Android | High | Needs device QA | [Open With](https://github.com/hdi200/aria/commit/d5cffd1e6ee0358d6a1c0b7bebd414540981b81c) handles Android file intents and was tested from Files. Reproduce the Drive-specific report on a device before treating it as a missing feature. Not the same as Samsung My Files (BUG-035). The owner saw it on a Pixel 6a: BUG-062. |
| IOS-063 | Swing playback control in the metronome menu | Switch playback between straight and swung feel without editing notation. | Both | High | Needs device QA | December 4, 2026: Playback & Practice has Straight / Swing, remembered per score. Swing plays the score's own swing, else desktop's default (eighths, 60%); hold Swing to pick eighths or sixteenths at 55–75%. Playback only; exports play as written. Test in TO_TEST.md. |
| IOS-064 | Auto-solo an individual part when opened | Hear only the selected part without manually changing the Mixer each time. | Both | High | Needs device QA | December 4, 2026, as desktop MuseScore: an open part plays the whole score with its own mix, the other parts muted until brought back in the Mixer; the full score keeps its mix. Before, a part played alone with no way to add others. Test in TO_TEST.md. |
| IOS-008 | Style text | Change how text looks (font, size, bold/italic), for example a tempo description like "Allegro". | Both | Medium | Proposed | For tempo text, staff, system and score text. |
| IOS-009 | Multimeasure rests on/off | Show long rests as one multimeasure rest, as in parts. | Both | Medium | Proposed | A toggle for the score/part's multimeasure rest setting. |
| IOS-016 | Consecutive identical time signatures | Add the same time signature twice in a row (4/4 then another 4/4). | Both | Medium | Needs device QA | The sheet required a different value; desktop allows both, and the engine (cmdAddTimeSig) ignores only an identical one on the same bar. Test in TO_TEST.md. |
| IOS-017 | Tie three-dot menu | Copy, Select Similar and other actions on a selected tie. | Both | Medium | Proposed | — |
| IOS-018 | Reset beams | Restore default (automatic) beaming in one action. | Both | Medium | Proposed | Related: the Beam menu in IOS-010. |
| IOS-020 | Keyboard-based note entry | Faster note entry from an external keyboard or keyboard-style controls. | Both | Medium | In progress | Exploratory. [Hardware drum entry and Shift to add to beat](https://github.com/hdi200/aria/commit/1c7e60396ff858c5de7ed5aeeea46e78e2964653) are in code. Scope any remaining pitched/keyboard work instead of treating keyboard entry as all-new. |
| IOS-022 | More chord-symbol formats | Enter add4, sus2, sus4 and optional parentheses. | Both | Medium | Proposed | Chord Entry has "sus" and "add" keys; check that sus2/sus4/add4 and parentheses parse and render as on desktop. |
| IOS-023 | Diminished major seventh chords | E°(maj7) and equivalent spellings are recognized, formatted and played correctly. | Both | Medium | Proposed | — |
| IOS-024 | Easier lyric re-entry | Return to existing lyrics and continue entry predictably. | Both | Medium | Proposed | See also BUG-011. |
| IOS-025 | Lyric auto-capitalization | No unwanted capitalization while entering lyrics. | Both | Medium | Proposed | Review whether the keyboard's auto-capitalization should be off for lyrics. |
| IOS-026 | Chord-style lyric workflow | Enter lyrics like chord symbols, with simple navigation between notes and syllables. | Both | Medium | Proposed | Exploratory; builds on IOS-013. |
| IOS-027 | Dotted half-note tempo unit | Use a dotted half note as the beat unit in tempo markings. | Both | Medium | Proposed | Beat units today: quarter, eighth, half, dotted quarter (`TempoBeatUnit`). |
| IOS-043 | Select frames and put page breaks on them | Start the music on a new page after an intro text frame, in the full score and in each part, without desktop MuseScore. | Both | Medium | Proposed | Let users select a vertical or text frame and add or remove a page or system break on it, including in parts. Verify save/reopen and desktop MuseScore compatibility. |
| IOS-045 | Paste at half or double duration | Reuse a copied passage at a different rhythmic scale. | Both | Medium | Proposed | [GitHub #10](https://github.com/hdi200/aria/issues/10). Reporter tried MuseScore’s Cmd+Shift+Q/W shortcuts; check whether the actions already exist under other controls. |
| IOS-046 | Resize the note-entry piano on large Android tablets | Make white keys easier to hit without accidentally touching black keys. | Android | Medium | Proposed | [GitHub #11](https://github.com/hdi200/aria/issues/11). Reported on a 14-inch tablet; consider adjustable keyboard or panel height. |
| IOS-047 | Choose side or bottom note-entry controls on Android tablets | Free up score space by hiding duplicate controls. | Android | Medium | Proposed | [GitHub #12](https://github.com/hdi200/aria/issues/12). Reporter wants the choice to keep only the side toolbar or only the bottom controls on a 14-inch tablet. |
| IOS-048 | Hide instrument names on the score | Keep an instrument’s sound while hiding its printed label. | Both | Medium | Proposed | [Google Play review, Nov 18](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). The reviewer used violin as an example. |
| IOS-049 | Raise maximum playback output | Hear playback clearly when the current output is already set to maximum. | Both | Medium | Proposed | [Google Play review, Nov 18](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). Separate from per-instrument balance; check headroom and clipping. |
| IOS-050 | Add ritardando and accelerando markings | Write gradual tempo changes into the score and hear them on playback. | Both | Medium | Proposed | [Google Play review, Nov 29](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). Distinct from the practice-only tempo ramp (IOS-035); check current marking support before implementing. |
| IOS-051 | Support custom SoundFonts and percussion maps | Keep the intended sounds and staff positions when using a custom MuseScore kit. | Both | Medium | Proposed | [MuseScore Android thread](https://musescore.org/en/comment/1340621) and [castanet follow-up](https://musescore.org/en/comment/1339152). Track .sf2 support and whether Aria can apply an accompanying .drm map. See BUG-046 for the scanner symptom. |
| IOS-052 | Show hidden instruments in the mixer | Mute or adjust parts that still play even when their staves are hidden. | Both | Medium | Proposed | [MuseScore Android thread](https://musescore.org/en/comment/1340621). The reporter uses hidden instruments in SATB arrangements. |
| IOS-054 | Change an individual measure’s actual duration | Set a short or irregular bar anywhere without changing the displayed time signature. | Both | Medium | Proposed | [MuseScore Android thread](https://musescore.org/en/comment/1340621). The reporter specifically wanted more than a pickup-only control; examples include final bars and bars after section breaks. |
| IOS-055 | Put multiple lyric words on one note | Fit a sung phrase on a single pitch without advancing note entry. | Both | Medium | Proposed | [MuseScore Android thread](https://musescore.org/en/comment/1340621). Distinct from adding additional verses or changing lyric entry behavior. |
| IOS-057 | Offer a way to discard an editing session | Experiment on a score without committing every change. | Both | Medium | Proposed | [MuseScore Android thread](https://musescore.org/en/comment/1340621). Current workaround given in the thread: duplicate the score before editing. |
| IOS-058 | Publish a searchable Aria user guide | Look up individual actions without following a full tutorial. | Both | Medium | Proposed | [MuseScore Android thread](https://musescore.org/en/comment/1340621). Start with common tasks that prompted questions, such as changing instruments, soloing, and starting playback from a measure. |
| IOS-066 | Select System | Select a whole system (every staff across its bars) in one step. | Both | Medium | Proposed | [U.S. App Store review, updated Nov 16](https://apps.apple.com/us/app/aria-music-notation-editor/id6779437781?platform=iphone&see-all=reviews). Same reviewer asked for Select Similar and multi-select; Select Similar (whole score or this staff) and Extend Selection already exist in the “…” menus. |
| IOS-067 | Lyrics in several verses | Enter verse 2, 3 and later under the same notes, not only verse 1. | Both | Medium | Needs device QA | December 6, 2026: the lyrics bar has a Verse stepper (up/down, as desktop's Ctrl+Up/Down); typing stays on the chosen verse on any note, and down starts a new verse. Engine `selectLyricsVerse`; saved as desktop 4.70 writes verses (`<no>`). Test steps in [TO_TEST.md](../TO_TEST.md). |
| IOS-068 | Brass band instruments | Write for a British-style brass band with its usual instruments and transpositions. | Both | Medium | Needs device QA | December 4, 2026: New Score lists Tenor Horn in Eb, Tenor Trombone, Baritone Horn and Tuba in Eb, each in bass clef and as a treble clef transposing part, plus a treble clef Tuba in Bb. They use MuseScore's own templates, so files open unchanged in desktop 4.7.x. Test steps in [TO_TEST.md](../TO_TEST.md). |
| IOS-069 | Choose the score's music font | Set a score in another music font, such as Petaluma, Finale Broadway or Ash. | Both | Medium | Proposed | [Google Play review, Dec 8](https://play.google.com/store/apps/details?id=com.hdi200.ariascore) (Lenovo Idea Tab Pro). The engine already bundles and draws Petaluma and Finale Broadway (OFL); Ash isn't bundled and its licence is unchecked. Save as MuseScore 4.70 style settings so desktop shows the same font. Overlaps IOS-040. |
| IOS-070 | Type chord symbols on a hardware keyboard | Enter chord names with a tablet or Bluetooth keyboard instead of the on-screen chord keys. | Both | Medium | Proposed | [Google Play review, Dec 8](https://play.google.com/store/apps/details?id=com.hdi200.ariascore) (same reviewer as IOS-069). Check first whether the Chord Entry text line (IOS-021) already takes hardware keys on Android since BUG-019's fix. |
| IOS-071 | Remove horizontal frames | Delete a horizontal frame from a score made on desktop. | Both | Medium | Proposed | [French App Store review, edited Sep 18](https://apps.apple.com/fr/app/aria-music-notation-editor/id6779437781) (brass band scores). Related to IOS-043, which selects frames. |
| IOS-072 | Dark mode | Use Aria in a dark room, or with the phone's dark theme, without a bright white screen. | Both | Medium | Needs device QA | Added December 16, 2026 at the owner's request. December 18: experimental Settings → Appearance (Light default, Dark, Auto); the UI goes dark and score pages are inverted on screen only (hue kept, files and exports unchanged). Not themed yet: Android's Kotlin note panel, tablet panel, piano and picker, the Duo stand panel and a few sheets ([IOS_CHANGES 184](../MuseReaderAndroid/IOS_CHANGES.md), TO_TEST.md). |
| IOS-073 | Choose the fingering symbols | Double bass (and other string) players need fingerings beyond 1–5: "o" for an open string, "+" for the thumb, and numbers with a bar over them. Let users pick which symbols the Fingering buttons show, keeping about six on screen. | Both | Medium | Proposed | User request by email. Desktop stores fingering as text, so any symbol saves and opens on desktop; check how desktop's own fingering palette writes o, + and barred numbers. Builds on IOS-012. |
| IOS-019 | Double barline at system start | Show a double barline at the start of a system where appropriate. | Both | Low | Proposed | Needs investigation: check how desktop MuseScore 4.7 handles it. |
| IOS-028 | Triplet tempo units | Use triplet-based beat units or rhythmic relationships in tempo markings. | Both | Low | Proposed | — |
| IOS-029 | Dot and triplet tempo modifiers | Apply dot and triplet as modifiers to a tempo note value instead of separate options. | Both | Low | Proposed | Would cover IOS-027 and IOS-028. |
| IOS-040 | Jazz font and Style menu | A jazz notation font and possibly a Style menu for the score's look. | Both | Low | Proposed | Related to IOS-008. Must save as MuseScore 4.70 style settings so desktop shows the same font. |
| IOS-056 | Adjust lyric position horizontally | Align lyric text under a note when the automatic position doesn’t fit. | Both | Low | Proposed | [MuseScore Android thread](https://musescore.org/en/comment/1340621). Track separately from the existing lyric spacing and recentering bug (BUG-011). |
| IOS-059 | Make score export easier to find on Mac | Find how to export an editable .mscz without knowing the share icon. | iOS | Low | Proposed | [MuseScore scanning thread](https://musescore.org/en/comment/1342474). The export path already exists in the top-right Share menu; this is a discoverability request. |
| IOS-065 | Localize the score workflow | Open, edit, play and export scores, and understand library access, in the user's preferred language. | Both | Low | In progress | First pass covers Polish, German, French, Spanish (Spain), Italian, Dutch, Swedish, Czech, Japanese, Korean and Russian, with English fallback and a manual choice in Settings. Phone and tablet checks and native musician review are still open. [Original Polish request](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). |

## Open bugs

| ID | Bug | User-visible failure | Platform | Priority | Status | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| BUG-019 | Android lyrics field loses focus after the first character | On the Pixel 10 Pro emulator, open Wiegenlied, select the voice's half note in bar 11, Text > Lyrics, and type a word. Only the first letter stays and the keyboard closes; later key presses do nothing until the field is tapped again. | Android | High | Needs device QA | [Nov 29 fix](https://github.com/hdi200/aria/commit/3d0db908125cf604e8db85be3d7bad144d019e48): hardware shortcuts no longer take focus from text fields. Checked on the Android tablet emulator; a physical keyboard/device check remains. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-020 | Third-party stylus leaves Note Entry on staff taps | Explicit Note Entry switches to Select when the stylus reports a normal touch. | Both | High | Needs device QA | Implemented November 17, 2026 (IOS_CHANGES #117): explicit staff entry accepts direct taps; automatic Pencil entry keeps finger selection. Interaction checks, iOS typecheck and repeated direct-touch staff entry on the Release iPad simulator pass. Physical stylus check pending. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-021 | Screen auto-lock interrupts playback | iPhone auto-lock dims/locks the score while music is playing (GitHub #9). | iOS | High | Needs device QA | [GitHub #9](https://github.com/hdi200/aria/issues/9). Foreground playback and count-in already request that the screen stay awake. Test 30-second Auto-Lock on a real iPhone during playback, then check normal locking after stop and completion. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-022 | Instrument replacement leaves linked parts stale | Changing an instrument updates the full score while an existing part retains the old sound/name. | Both | High | Needs device QA | Reproduced and fixed across master/excerpts with desktop transposition and undoable title changes. Native playback setup, undo/redo, save and reopen pass; device listening pending. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-023 | Imported individual parts reuse a grouped excerpt | Five different instruments all show Komp section and the same grouped score (B-01). | Both | High | Needs device QA | Exact synthetic MSCZ reproduction now yields separate individual views. The custom group survives save/reopen. Native regression passes; original user file unavailable and iPad UI check pending. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-032 | Score fixes misfire and keep coming back | Review Score Fixes offered "Lyric Hyphens" on scores made in desktop MuseScore, and the sheet reappeared every time a score with skipped fixes was opened. | Both | High | Needs device QA | November 25, 2026 (IOS_CHANGES #135): the Lyric Hyphens check is removed, and kinds of fixes skipped for a score aren't offered again. Typecheck and native tests pass. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36); device checks remain. |
| BUG-033 | iPad crash when the Pencil interaction turns on | TestFlight 7.7.1 (18), iPad Pro 12.9" (M2), iOS 27.0: the app crashed inside SwiftUI hit-testing (`_UIHostingView._hitTest`, nil unwrap) while the reader switched into editing or annotation. | iOS | High | Needs device QA | November 25, 2026 (IOS_CHANGES #137): the Pencil interaction stays enabled and its double tap is gated in the delegate. Not reproduced; needs a device check with a hovering Pencil (TO_TEST.md). Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-035 | Android import from Samsung My Files does nothing | Galaxy Tab S7 (One UI): Import opens only Samsung's file browser, and after picking an .mscz nothing happens. | Android | High | Needs device QA | November 25, 2026: unreadable picks looked like a cancel, and extensionless files lost their type. Import now asks for Android's own picker, reports failures, and checks octet-stream files. Verified on the tablet emulator; needs a real Samsung. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-037 | Android scan camera never starts | On a Galaxy Tab S7, Scan with Camera never opens the camera. | Android | High | Needs device QA | November 25, 2026: if Google's document scanner fails or doesn't open within 15 s, Aria falls back to the camera app. Verified on the emulator; the Tab S7's real cause is unconfirmed and needs the device. Fix is in iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-052 | Crackling on the last measure during playback | Playing an `.mscz` file gives a constant crackle in the very last measure. | Android | High | Needs device QA | [Google Play review, Nov 15](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). Android 1.2.3 on a Galaxy S25 Edge. Raised to High by Jack, December 3, 2026. Cause found December 6: past the last note, every silent tail chunk rebuilt the playback stream (new synths, SoundFont reload) under the FluidSynth lock, which the Android audio callback waits up to 4 ms for each buffer; the renderer reaches the tail while the last measure plays. Fixed in the engine: the stream moves through the tail without a rebuild (about 40 resets per score down to 1, audio sample-identical). Not audible on the emulator; device check in TO_TEST.md. |
| BUG-017 | Closing Lyrics jumps back to the page top on Android | On the tablet, open Lyrics at Widmung bar 10 and close the entry panel without typing. The reader jumps to the top. | Android | Medium | Investigating | Also saw a saved empty lyric flagged by Review Score Fixes after this check. Removed the empty lyric from the emulator score using the app's backed-up repair. |
| BUG-018 | Seeking late in a Tempo Ramp can count an extra loop | With a ramp active, seek to the last quarter of the loop. The audio player restarts at the first bar and the ramp can advance. | Both | Medium | Confirmed | Reproduced with the current seek and repeat logic in a focused Swift check. The reader records the requested position while the player lands at the loop start. Verify with the playback scrubber on iPhone Duo. |
| BUG-024 | Instrument drag previews can disagree with score order | Cancelled/outside-row drops can leave a reordered list without an engine edit. | Both | Medium | Needs device QA | Accepted-drop-only commits in both instrument views; stable part IDs survive queued moves. Production drop delegates and native edit sweep pass. iPad drag/save/undo smoke check pending. |
| BUG-025 | Choir-to-flute MSCZ reportedly plays piano | Instrument-change import sometimes uses piano instead of choir/flute. | Both | Medium | Investigating | Standard MSCZ import/part/save/reopen regression passes. A custom/unrecognized instrument ID reproduces the engine's piano fallback despite a choir MIDI program; fixture retained without changing sound selection. Need the reported original score. |
| BUG-043 | Selection and notes look offset while editing, mostly zoomed in | After an edit, or when selecting while zoomed in and scrolling, the blue selection sat off the note under it, and parts of the page could show notes shifted or doubled; the selection buttons trailed the page while scrolling. | Both | Medium | Needs device QA | Found by reading the code, not reproduced. Pages still showing a pre-edit render draw the pre-edit selection, tiles no longer cross-fade, and the scroll position updates in the same frame. iOS typecheck passes; iOS and Android device checks pending (TO_TEST.md). |
| BUG-046 | Scanned two-line castanet notes use the stock kit’s staff positions | A concert castanet scan preserved the two-line staff and voice stem directions, but assigning Big Kit put some notes on the wrong lines or spaces. | Both | Medium | Investigating | [Public castanet report](https://musescore.org/en/comment/1339152). [Scanner regression](https://github.com/hdi200/ScoreScanner/commit/f838aa1b75990ecbee562d37e93f162f61db1a4b) covers the printed staff. Verify imported note positions and playback with the intended map separately from recognition (IOS-051). |
| BUG-047 | Scanned hairpins can point in the wrong direction | A tester reported that some scanned crescendo or diminuendo hairpins face the wrong way. | Both | Medium | Investigating | [MuseScore scanning thread, Nov 23](https://musescore.org/en/comment/1342474). Request or find a reproducible printed example and compare with the current scanner. |
| BUG-048 | Scan can read a diminished chord symbol as major | A low-resolution jazz-style piano score screenshot produced a major chord where the original showed a diminished chord. | Both | Medium | Investigating | [MuseScore scanning thread, Nov 20](https://musescore.org/en/comment/1342474). One reported example; verify against the current scanner before assigning scope. |
| BUG-049 | Tuba playback is barely audible in a brass quintet | A reviewer could barely hear the tuba while playing a brass quintet score. | Both | Medium | Investigating | [Google Play review, Nov 29](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). Check the source score, dynamics and relative mixer output before treating this as the same issue as maximum playback volume (IOS-049). |
| BUG-050 | Whole-score view can remain blurry until rezooming | An Android reviewer said the score stayed blurry until zooming in, out, then in again. | Android | Medium | Investigating | [Google Play review, Nov 29](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). Check the current build and compare with BUG-043 before deciding whether the rendering problems share a cause. |
| BUG-051 | Android note-entry keyboard lags while changing octaves | A reviewer noticed lag switching octaves on the mini piano despite better editing speed on their phone, and still saw lag on their tablet. | Android | Medium | Needs device QA | [Google Play follow-up, Nov 29](https://play.google.com/store/apps/details?gl=us&id=com.hdi200.ariascore). Device models and build not stated; profile octave changes separately from general tablet editing speed. Dec 6: Octave is no slower than Half step (Galaxy Tab A9+, release, tap → edit on screen median 411 vs 431 ms; piano re-centres correctly). Every pitch edit spends one ~300 ms frame, ~280 ms of it Compose recomposition: the lag is general edit latency on slower tablets. Dec 7: the reader's top level read the editing state for the drum shortcut keys, so every edit rebuilt the whole reader on Android; that read now has its own scope. Tab A9+ release A/B/A/B: Octave 412 → 380 ms, Half step 415 → 385 ms, slowest frame 305 → 270 ms. Then the tool palette, the duration row, the mode bar, undo/redo and the arrows skip rebuilding while what they show is unchanged: Octave 360 → 205 ms (A/B/A/B, release), Half step 360 → 343 ms (its accidental highlight still rebuilds the palette and row). Buttons checked on the tablet. Midrange Galaxy Tab S9 FE, original vs both changes: Octave 318 → 155 ms, Half step 301 → 264 ms. Then the palette and duration-row buttons were reused one by one, so a half step rebuilds only the accidentals: Half step 332 → 281 ms on the Tab A9+ (Octave unchanged). |
| BUG-053 | Footer "last updated" date shows a placeholder | A score whose header or footer uses MuseScore's last-modified macros (`$M`, `$m`) showed "YYYY-MM-DD" and "HH:mm:ss" in Aria instead of the file's date. | Both | Medium | Needs device QA | Fixed December 6, 2026: the render core reports opened files as saved, as desktop does, so the footer shows the file's last-modified date (ISO format, as desktop prints it). Native test added; check on a device. |
| BUG-063 | Bottom of the tablet Edit panel hidden under Android's navigation buttons | On an Android tablet in landscape, the bottom of the Edit panel sat under the system's back, home and recents buttons: the drum pad's Additional Percussion row and Show more button couldn't be tapped, and the bottom of the piano keys was hidden (user report, December 16, 2026; "this worked fine before"). | Android | High | Needs device QA | December 16, 2026: the reader is drawn edge to edge, and on phones the tool bar fills the space above the navigation bar; the tablet panel has nothing there, so its last 56 dp ran under the taskbar. On the Medium Tablet emulator with 3-button navigation, 1.6.3 (41) was already clipped the same way, so it isn't new in 1.6.4; phones were fine in both. Fixed: a Kotlin spacer as tall as the navigation bar under the tablet panel (`AriaNavigationBarSpace` in `AriaTabletPanel.kt`, IOS_CHANGES #182). Checked on the emulator: landscape and upright, 3-button and gesture navigation; Show more opens; the phone layout is unchanged. Steps in TO_TEST.md. |
| BUG-062 | Score opened from Google's Files app or Google Drive doesn't show up | On a Pixel 6a, opening an .mscz from Files by Google or Google Drive with Aria, the score didn't show up (the owner's report, December 16, 2026; not yet clear whether Aria opened at all or opened without the score). | Android | High | Investigating | Reproduce on a Pixel 6a or a Pixel emulator with both apps: does Aria open, does the score reach the library, and what does logcat show for the incoming intent (content URI, MIME type, file name)? Same area as IOS-061 (Drive handoff); Open With was only tested from the emulator's Files app. |
| BUG-061 | A score with problems could lose its untouched copy | None reported; found by reading the code. If backing up the original failed (for example, a full device), Aria saved over it anyway. | Both | Medium | Fixed | December 14, 2026: the backup of a score that opened with a notation warning counted as done before the copy ran, and a failed copy was only logged. Now the save waits for the copy; if it fails, the file stays untouched, the edits stay in memory, and Retry tries again (`ScoreReaderStateAutosave.swift`, IOS_CHANGES #171). Steps in TO_TEST.md. |
| BUG-060 | Other engine crashes found by the slur stress test | None reported by users yet; random edits under AddressSanitizer crash in these places. | Both | Medium | Confirmed | Found December 14, 2026 (slur scores, seeds 1–4, 300 steps); each also crashes with the BUG-059 fix turned off, so they're older. Most common: two-note tremolo chords freed twice when a part is first built (`slurs-25`, `slurs-tremside`); a note freed during a time signature change (`undoRemoveMeasures`, `demos/Dynamic_Strings` seed 1); a tie freed twice after adding a note to a tied chord (slurs-3 seed 2); a tie jump list reading a freed note (slurs-30 seed 3); a hairpin's snap link to a freed item (`Dynamic_Strings` seed 3); `makeGap` using a null rest inside a tuplet (slurs-9 seed 2); and single cases in `Autoplace`, `RepeatList::unwind`, `Selection::lastChordRestInRange` and `SlurTieLayout::getSegmentShape`. Fuzz edits can also leave a bar too long or with notes past its end, which desktop then reports as corrupted (`staff-scaling-1` seed 2, slurs-10 seed 4, `measure-repeat-1` seed 29038 with a check every 25 steps; it happens with and without the BUG-059 fix, depending on the run). Also, from fuzz seed 29 on December 14 (both crash the same way on 1.6.3's engine): a key signature change crashes layout in `ChordLayout::fillShape` (`vtest/scores/arpeggio-3` seed 29006, step 80), and saving crashes while writing a note's spanner (`SpannerWriter` → `Location::fillPositionForElement`, `vtest/scores/guitarDive-1` seed 29024, step 50; guitar bends). The save one matters most, because Aria autosaves. Narrowed December 14, 2026: both guitarDive faults are MuseScore's own code. (1) Changing the time signature, undoing it, then making any other edit frees a chord that a guitar bend still points at; the next layout or save reads the freed note (`GuitarBend::endNote`). (2) On the score saved after 64 of those edits, Select All then Delete leaves two undo records owning the same note bracket (`RemoveNoteParenthesisInfo` and `RemoveElement`); closing the score frees it twice. Desktop MuseScore 4.7.8 crashes the same way on that file (open, Select All, Delete, close without saving); for (1) it didn't crash but saved the 8 leftover bend copies. Both are now guarded in Aria's engine (`ENGINE.md`, "Guitar bends"), so `guitarDive-1` seed 29024 no longer crashes (150 edits, AddressSanitizer); `arpeggio-3` and the others above are still open. Native crashes and their MuseScore reports: `sandbox/engraving/compat/NATIVE_CRASHES.md`. Replay tool: `score_render_steps` in the host build. |
| BUG-059 | App closes after switching back to the full score | After editing a score with slurs and viewing a part, switching back to the full score closed the app. | Both | High | Fixed | Play vitals, Android 1.6.3 (41), Galaxy S25 FE: layout read a slur whose end chord had been freed (`ChordLayout::checkStartEndSlurs`). MuseScore bug: some edits set a slur's ends directly, so the chords' slur lists went stale. Fixed December 14, 2026 in the engine (`ENGINE.md`, "Slurs left on removed or freed chords"); needs the Android and iOS engines rebuilt. Slur stress test, 140 runs: 20 crashes with the fix turned off, 17 with it on, and none of those left in slur lists or on removed chords. Other crashes: BUG-060. Steps in TO_TEST.md. |
| BUG-058 | Android toolbars look grey with dark edges | After 1.6.1 the edit screen's mode bar, palettes, panels and the reader's top pills were grey with a heavy dark rim. | Android | High | Needs device QA | User report, December 10, 2026. The 1.6.1 shadow change (BUG-056) set the shadow colour inside `Paint().apply { }`, where `alpha` is the Paint's own alpha (255), so every `ariaShapeShadow` was solid black and showed through the see-through bars. Fixed December 10 in `AriaShapeShadow.kt` (colour computed once outside the block); checked on the Medium_Tablet emulator, mode bar back to white. |
| BUG-057 | MIDI keyboard note entry lags and misreads notes | A reviewer using an Arturia MiniLab sees a delay before notes appear and notes that are recognised wrongly. | Both | High | Investigating | Google Play review, Dec 7. Suspects from the code: a note is entered only after every key is up (+35 ms, or 700 ms held), so overlapping (legato) notes merge into one chord; a lost note-off makes that pitch ignored on the next press; the Android parser (`AriaMidi.kt`) drops the rest of a packet after any 0xF_ byte (clock, active sensing) and loses a message split across `onSend` calls (Android recommends `MidiFramer`). Plus general Android edit latency (BUG-051). |
| BUG-056 | Android app closes unexpectedly, again and again | The same MiniLab reviewer says the app keeps closing. | Android | High | In progress | Google Play review (Paarth K, 1.5.4, crashes on their tablet). Play vitals for 1.5.4, fixed December 7, 2026, not yet checked on a device: (1) tablets (Galaxy Tab S10, Lenovo Idea Tab Pro) crashed in `RecordingCanvas.throwIfCannotDraw` from Compose `dropShadow`: the page shadow (`ariaShapeShadow`) drew a bitmap the size of the zoomed page (up to 6×), past Android's 100 MB limit; `AriaShapeShadow.kt` now draws a blurred rounded rectangle with no bitmap. (2) Android 9 crashed on every touch: `Trace.isEnabled()` is API 29+, now version-checked in `Main.kt`. (3) Dragging over bars crashed in `Selection::clear` → `canvasPos` (Galaxy Tab) and in `InputState::moveInputPos` → `MeasureBase::tick()` (Galaxy A56): edits left removed items selected, and a multi-bar rest's first bar was found through an out-of-date pointer; engine patches in `ENGINE.md` (`Selection::removeUnplacedElements`, `Measure::mmRestFirst`). (4) Transpose score crashed in `Score::setSelection` restoring a selection of replaced items; it now restores positions. Still open: a layout crash opening one file (`updateLineAttachPoints`, 1.5.1), a MusicXML exception not caught in `aria::openSession`, engine start on the main thread, and ANRs on low-memory phones. December 11, 2026: Play vitals has no 1.6.x data yet; 1.5.4 ANRs (0.82%, about 8 users) are mostly slow view updates on the main thread (score reader, top bar, wide mini piano, Swift–Java conversions), plus one disk check from LibraryView for a bundled file. That one is fixed: `AriaAssets.kt` copies the language catalogs, templates and sound bank on a background thread at launch and remembers checked files, so lookups while drawing don't touch storage (TO_TEST.md). Cloud OPPO A38 (same Helio G85 class as the Oppo A18 behind the remaining 1.5.4 ANRs), Goldberg score: Java heap stays about 25 MB with no long GC pauses, so the A18 stacks waiting inside JNI are not a Java GC problem. Edit mode is: 153 of 166 slow frames were the UI thread (opening a score 0.75–0.9 s frames, entering edit mode up to 0.86 s, note edits about 150 ms), so the rest of the ANRs are the Android latency work (HANDOFF-ANDROID-LATENCY.md round 3). December 14, 2026, all 22 ANR events in Play's 28 days (details in HANDOFF-SLUR-UPDATE-PERF.md, "ANR review"): 8 of the 13 on 1.5.4 were the main thread building reader/editor views or converting Swift values to Java (Oppo A18); engine-start and bundled-file waits appear only on 1.2.3–1.5.2 and are fixed; 1.6.3 has one, at launch on a Galaxy A05, while the engine thread scanned every system font. Memory also climbs: total about 530 MB at the library, 660 MB with the score open, 1 GB after entering edit mode and 16 edits (native heap 440 MB; GPU 308 MB, of which HWUI keeps 194 MB as 35 scratch render targets, purgeable), which is heavy for a 4 GB phone. Next: find what creates the full-size offscreen layers in edit mode, and what grows the native heap per edit. |
| BUG-054 | Editing a lowercase chord symbol locks the chord keys | Editing a chord saved in lowercase (such as `c7`) filled the field with it, but only the note letters worked until the chord was erased. | Both | Medium | Needs device QA | Fixed December 6, 2026: the chord builder accepts a lowercase root and leaves the chord as saved, since a lowercase root can mean minor. Unit test added; check on a device. |
| BUG-055 | Playback sounds quiet on Android tablets | A tester said playback on their Android tablet (a Lenovo tablet) sounds soft, while the iOS app sounds fine. | Android | High | Needs device QA | Tester report with a video, December 8. Cloud Galaxy Tab A9+ check: Aria's low-latency (MMAP) stream skipped Samsung's speaker effect that every other music app gets, at the same system volume. Partly fixed December 8: score playback uses a normal stream with its own audio session, and only tap-to-hear stays low-latency, so Aria now plays on the same deep-buffer output as other music apps. Galaxy Tab recheck: MySpace still attaches only to MediaPlayer streams (audioserver's check reports `mp 0` for Aria's AAudio stream, `mp 1` for MediaPlayer), so Aria may still sound thinner on Samsung. Device check in TO_TEST.md. Related to IOS-049. Lenovo check (cloud Tab M11, 1.6.2, December 10): Aria's stream gets Lenovo's Dolby DAP and Dolby's music volume effect like other music apps, so the output path is fine there; the tester still finds it quiet on 1.6.1, and the rendered score peaks about 14 dB below full scale, so the next step is louder playback in Aria itself (IOS-049). |

## Done and closed

Finished, deferred and closed items, by ID.

### Feature requests

| ID | Feature request | User need | Platform | Priority | Status | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| IOS-001 | Global score transposition | Change the key of a song and transpose the entire score in one action. | Both | High | Done | Available from More; notes, chord symbols, the initial key, and later key changes are transposed. |
| IOS-002 | Temporary transpose in View mode | Quickly view a score in another key without entering Edit mode or changing the underlying file. | Both | High | Done | Uses a temporary presentation copy; PDF, image, and print sharing reflect that view while editable exports retain the original score. |
| IOS-003 | Preview a chord by tapping it | Hear whether a chord sounds correct without starting score playback. | Both | Medium | Done | Tapping an existing chord symbol in Edit mode previews MuseScore's realized pitches. |
| IOS-004 | Reposition supported score elements by dragging | Directly reposition commonly adjusted text and markings instead of having them locked in place. | Both | Medium | Done | First phase: text, dynamics/expressions, tempo, markers/jumps/rehearsal marks, and chord symbols. |
| IOS-005 | Import multiple files at once | Bring several score files into ARIA in a single import operation. | Both | High | Done | The document picker allows multiple selection on iOS and Android; the Choose Scores review imports the selected files together. |
| IOS-006 | Duplicate scores | Copy a score to try changes or keep versions. | Both | Medium | Implemented | Duplicate is in the library's hold-down menu and makes an exact copy (same title; the music is untouched). Rename was dropped: Edit Info already changes the title. Included in [November’s What’s New](https://github.com/hdi200/aria/commit/a9d9c837921cd8774381bd51e1b24432c577f724). |
| IOS-010 | More note-entry durations and options | Enter faster notes and less common durations without leaving note entry. | Both | Medium | Done | 32nd and 64th notes, double dot, Beam and Tremolo menus, grace notes, ornaments, arpeggio and double accidentals, behind the up arrow at the right end of the note-entry toolbar. Tested on iPad, iPhone and the Android phone emulator; a device and the Android tablet remain. Confirmed working by Jack, December 3, 2026. |
| IOS-011 | Metronome tempo in View mode | Change the playback tempo without entering Edit mode. | Both | Medium | Implemented | From the metronome button in View mode; doesn't change the score. Covered by the practice speed in the Playback & Practice panel (IOS-030), which works in View mode. |
| IOS-012 | Fingering entry under Text | Add or remove finger numbers beside individual notes with large touch controls. | Both | Medium | Done | Text > Fingering opens 1–5 and Remove. Digits advance to the next note. Fingerings support undo/redo and can be dragged without changing their note attachment. iOS touch checks passed; Android drag testing remains. |
| IOS-013 | Chord builder in the Text deck | Build chord symbols with touch buttons while keeping the score visible, and prefill existing symbols when navigating. | Both | Medium | Done | Text > Chord Text: root, quality, extension and alteration buttons with Done and Previous/Next. Existing symbols prefill in both directions, and Done returns to Text on phone and tablet. Verified on iPad. |
| IOS-014 | Tempo editor with optional tempo text | Enter a readable marking such as Allegro followed by a metronome tempo that remains playable and desktop-compatible. | Both | Medium | Done | Beat/BPM preview, optional text, beat-unit buttons and number pad. Saves a native MuseScore TempoText (Follow Text, real playback speed); desktop compatibility checks pass. Verified on iPad and the Android phone and tablet. |
| IOS-015 | Note and chord editing usability pass | Selection, tool switching, note replacement and harmonic chord entry work as one predictable editing experience. | Both | High | Deferred | Track specific defects rather than redesigning Select broadly. See IOS-062 for the narrower discoverability report. |
| IOS-021 | Chord-symbol entry with a text field | A keyboard for chord entry while keeping a text field at the top for typing chord names. | Both | Medium | Done | Since November 9, 2026 (IOS_CHANGES #88), Chord Entry keys type into a line at the top of the panel with a blinking cursor, and existing chords show there to erase or add to. Typing chord names on the system or a hardware keyboard isn’t supported; open a new item if that’s wanted. |
| IOS-030 | Practice playback speed | Play at 25% to 200% with an easy reset to 100%, without changing the score. | Both | High | Implemented | Overlaps IOS-011; see IOS-031 to IOS-033. Built November 10, 2026 (IOS_CHANGES #92): Playback & Practice panel from the metronome button. 25-150% with presets; Verified on the iPad simulator and Android tablet emulator. At 50%, Widmung's playback duration went from 2:14 to 4:29. |
| IOS-031 | Speed keeps tempo changes and pitch | A practice speed scales every tempo change in the piece and doesn't change pitch. | Both | High | Implemented | Part of IOS-030. Built November 10, 2026 (IOS_CHANGES #92): Playback & Practice panel from the metronome button. Native playback tests preserve the pitches and scale both 120 BPM and 60 BPM passages at 50% and 150%. |
| IOS-032 | Practice speed per score | Each score remembers its own practice speed. | Both | Medium | Implemented | Not saved in the score file, so desktop compatibility is unaffected. Built November 10, 2026 (IOS_CHANGES #92): Playback & Practice panel from the metronome button. 50% persisted across relaunch on the iPad and iPhone simulators and both Android emulators. |
| IOS-033 | Practice speed with loop, metronome, count-in | Looping, the metronome and count-in follow the practice speed. | Both | High | Done | Part of IOS-030. Native tests verify the two-bar click sequence at 50%, including a pickup. Confirmed working by Jack, December 3, 2026. |
| IOS-034 | Metronome and playback settings page | A discoverable settings page instead of tap-to-toggle and hold-for-options, with relative tempo (e.g. 70%) and clear metronome controls. | Both | Medium | Implemented | Overlaps IOS-011 and IOS-030. Built November 10, 2026 (IOS_CHANGES #92): Playback & Practice panel from the metronome button. Replaces tap-to-toggle / hold-for-options. Not yet: relative tempo beyond the speed control, accent first beat. |
| IOS-035 | Tempo ramp practice | Optionally raise or otherwise change the playback speed step by step while practicing. | Both | Low | Implemented | Depends on IOS-030. Configurable repeats with an estimated time to target; verified on iPad and the Android emulators (IOS_CHANGES #93, #95). Still missing: a Tempo Ramp action for an Edit-mode range selection. |
| IOS-036 | Count-in options | Turn count-in on or off, with a two-bar count-in or a short starting delay. | Both | Medium | Implemented | Built November 10, 2026 (IOS_CHANGES #92): Playback & Practice panel from the metronome button. Off / 1 bar / 2 bars. Not yet: a short starting delay. |
| IOS-037 | Smooth playback following | Score following and auto-scroll stay smooth, especially at the bottom system. | Both | Medium | Done | Fixed November 10, 2026: while editing, the playing bar stays in the free area above the edit panel (iOS `followPlaybackAbovePanel`, Android anchored scroll). Verified on iPad, iPhone 17 Pro and both Android emulators. Shares a cause with BUG-009 and BUG-010. |
| IOS-038 | Playback keyboard doesn't cover the score | The on-screen piano keyboard never hides the last measure or other content during playback. | Both | Medium | Done | Fixed with IOS-037 on November 10, 2026: the playing bar no longer plays behind the edit panel or keyboard. Related to BUG-002 and BUG-010. |
| IOS-041 | Scan printed sheet music | Turn a photo, camera scan or PDF of printed music into an editable score. | Both | High | Shipped | Scan-to-edit is available on iOS and Android. [Both release builds were prepared with ScannerCore 0.1.30](https://github.com/hdi200/aria/commit/a6603946fc14218e0ff9214bf64133ff59276e57). Track specific scanning errors separately. |
| IOS-042 | Voice picker on phones | Choose voices 1–4 from the expanded note-entry tools on iPhone and Android phones. | Both | Medium | Done | More Notes starts with a V1 dropdown using the existing engine action. Verified November 17 on the iPhone 17 Pro simulator and Pixel 10 Pro emulator, including Undo. |
| IOS-044 | Stand-in fonts for desktop fonts | Scores set in desktop fonts the phone lacks (Arial Black, Calibri, Arial on Android) should keep their look and line breaks. | Both | High | Implemented | Missing fonts are substituted for display; saved scores keep the original font names. See [build prep](https://github.com/hdi200/aria/commit/3758bd5c663ff50ea9480db6953ce34d62c9a860) and the [device and round-trip checks](../TO_TEST.md#stand-in-fonts-november-25-ios-044). |
| IOS-053 | Solo an instrument from the score | Isolate a single part without opening the mixer. | Both | Low | Deferred | [MuseScore Android thread](https://musescore.org/en/comment/1340621). Existing workaround: open Mixer and tap Solo. This is only an optional faster path from the score. |
| IOS-062 | Discoverability of note selection actions | Know that the blue ellipsis applies to the selected note. | Both | Low | Deferred | [U.S. App Store feedback](https://apps.apple.com/us/app/aria-music-notation-editor/id6779437781?platform=iphone&see-all=reviews). Track a clearer link between the selected note and its actions; a broad redesign is out of scope. |

### Bugs

| ID | Bug | User-visible failure | Platform | Priority | Status | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| BUG-001 | Add Instruments actions move off-screen | With seven or more selected instruments, the sheet can overflow vertically; at nine, Cancel and Add Instruments may become unreachable. | Both | High | Done | The iPad selected/in-score column now scrolls inside the fixed-height sheet, leaving the action header fixed. |
| BUG-002 | Edit panel covers the last page's bottom system on iPad | On iPad, the edit keyboard and toolbar panel sometimes covers the bottom system of the last page, in any score (1-page scores too), and it can't be scrolled into view. | iOS | Medium | Done | Fixed with BUG-009 and BUG-010: it was the bottom system of whichever page is last, in any score length. |
| BUG-003 | Segno drawn too small | A segno looked smaller than expected. | Both | Low | Not reproduced | Checked November 2, 2026: a segno in an opened score draws at exactly the same size as in MuseScore 4.7.5. A segno just added in Aria was not checked separately. |
| BUG-004 | Highlighter strokes change shape after editing | On iOS, after editing and going back, highlighter strokes can change shape or break into dots; reopening the score shows them normally. | iOS | Medium | Done | Leaving Edit now refetches the per-measure rects the strokes hang from. Verified November 10, 2026 on the iPad simulator. Still to do: keep one gesture's pieces together as a safety net. |
| BUG-005 | Fingering locks editing after the last note | Entering a fingering on the last note before empty bars leaves the keys and editing controls disabled. | Both | High | Done | Rest skipping compares stable navigation positions instead of render data. Regression test and iPhone 17 Pro UI checks pass; iOS and Android builds pass. |
| BUG-006 | Note entry unpredictable after selecting a note | After selecting an existing note, changing pitch or duration or switching tools can unexpectedly affect other editing states. | Both | High | Not reproduced | An earlier iPad reproduction attempt did not reproduce the problem. Not independently confirmed fixed; reopen with current reproduction steps. |
| BUG-007 | Chord tool turns off when selecting another note | With a note selected, turning on harmonic chord entry and then selecting another note sometimes turns the tool off and changes the note instead. | Both | High | Done | Fixed November 10, 2026 (IOS_CHANGES #90): chord mode stays on across selections, and a key adds to the selected note instead of replacing it. Verified on iPad, iPhone 17 Pro and both Android emulators. |
| BUG-008 | Note value changes during chord editing | Editing a selected note, or using harmonic chord entry, can change the note value shown in the duration selector. | Both | High | Done | Fixed November 10, 2026: adding a pitch to a selected chord starts note input with that chord's own value (`handleKeyboardPitch`). Native test, plus iPad and Android tablet checks. |
| BUG-009 | Bottom system recenters or snaps back | Selecting or editing the bottom system of a page sometimes jumps toward the top or snaps back, especially on the last page. | Both | High | Done | Fixed November 9–10, 2026 (IOS_CHANGES #89, #90): any Edit-mode selection keeps the extra scroll room, Select taps nudge a hidden bar into view, and Android places the bar relative to where the page really is. Verified on iPad and the Android tablet; iPhone not checked. Same root as BUG-002 and BUG-010. |
| BUG-010 | Keyboard covers the final system | The last system can't always be scrolled above the editing keyboard; the last page behaves differently from the others. | Both | High | Done | Same cause as BUG-009. Android fixed November 10, 2026 (#90). Verified on both Android emulators and the iPhone 17 Pro simulator. |
| BUG-011 | Lyrics spacing and recentering on page 1's last system | Entering or re-entering lyrics on the final system of page 1 gives strange spacing and recentering. | Both | High | Done | Fixed November 10, 2026: when zoomed, only the page view places the bar (`activeNotationAnchorOffset`); Android fixed in `AndroidZoomableImageView.updateBounds`. Verified on iPad and both Android emulators; iPhone device check remains. Closing Lyrics on the Android tablet: BUG-017. |
| BUG-012 | Landscape page turns unreliable | In landscape, especially single-page mode, tapping outside the page doesn't always turn the page. | Both | High | Done | Fixed November 10, 2026 (#90): side-margin taps are recognized on the scroll view. Verified in both directions on iPad and the Android tablet emulator. |
| BUG-013 | View Mode key setting resets | Changing the key in View Mode's Edit interface and returning to View Mode resets it. | Both | High | Done | Related to IOS-002 (temporary transpose). Fixed November 10, 2026 (#90): the temporary key is reapplied after Edit. Verified on the iPad simulator and Android phone emulator (Ab kept after Edit → Done). |
| BUG-014 | Chord mode Enter changes to Continue | The chord button changes from Enter to Continue when no chord has been entered. | Both | High | Done | Not reproduced November 10, 2026: the Chord Entry button always reads “Enter” since the plain typing keyboard (IOS_CHANGES #88). |
| BUG-015 | Score renamed after editing | After any edit (even one undone), the library shows the score's top heading as its title, e.g. Wiegenlied became "5 Lieder, Op.49", Widmung became "Myrthen, Op.25". | Both | High | Done | The engine read the printed Title before the Work Title field. Fixed November 10, 2026 (IOS_CHANGES #90); verified on iPad and the Android phone; round trip unchanged. |
| BUG-016 | Tempo Ramp misnumbers bars after a pickup | In Wiegenlied, select printed bars 5–8. The range highlights and plays the correct bars, but the sheet says 6–9. | Both | Medium | Done | Reproduced on iPad and Android. The redesigned sheet omits the bar-number banner and shows the target loop and estimated time. |
| BUG-026 | Android Choose Photo does nothing | Scan > Choose Photo closes its menu without opening a picker; the file route works. | Android | High | Done | Fixed November 18, 2026: the PhotosUI task is attached directly. Verified on the Pixel emulator: the picker opens, and the scan plays and saves. |
| BUG-027 | Android scanning beta notice flickers | The first-scan notice repeatedly changes height. | Android | High | Done | Fixed November 18, 2026: mark inner content with popoverPanelScrollContent, matching the metronome/parts panels, instead of measuring the outer viewport. Three matching title/button bounds over 2.48 seconds before dismissal. iOS typecheck: 0 errors, existing 72 warnings; iOS sizing unchanged. |
| BUG-028 | Invalid tuplets crash headless warning dialog | Add Tuplet can dereference an absent InteractiveProvider. | Both | High | Done | Build23 Play stack reproduced with a 512th-note quintuplet. Missing provider now returns Cancel; rejected tuplets roll back the whole bridge command. Focused tests and full native 10/10 suites pass; all compatibility results unchanged. Android engine rebuilt; earlier iOS IPA is unchanged. |
| BUG-029 | Transposed keyboard replacement can treat a rest as a chord | Low written MIDI pitch on a transposing staff can become the rest sentinel and crash upNote. | Both | High | Done | Written MIDI1 on B-flat staff reproduced the Play upNote+28 fault. Bridge preflights sounding MIDI range; engine checks actual inserted element type and nonempty chord. Regression/control/rollback tests and compatibility comparisons pass. Exact production score is unknown. |
| BUG-030 | Android scan progress sheet jitters | The scanning sheet moves up and down while a scan runs. | Android | High | Done | Fixed November 18, 2026: the sheet measures its own content (`popoverPanelScrollContent`); the same fix went into the pickup, time and key signature editors. Rule in `MuseReaderAndroid/AGENTS.md`. Android 1.3.0 (26). |
| BUG-031 | iOS loop highlighting queues a page turn | Holding a bar near a page edge, dragging to highlight a loop and lifting turns the page before playback. | iOS | Medium | Fixed | Implemented November 19, 2026: iOS simultaneous swipe navigation yields while a playback selection is pending, including asynchronous bar loading. Production policy checks and full typecheck pass (0 errors, unchanged 72 warnings). Verified on iPad November 21; iPhone check remains in TO_TEST.md. |
| BUG-034 | Time signature change can freeze and run out of memory | Changing the time signature so a barline falls inside the last note of a tuplet left one tuplet spread over two bars; the next time signature change then copied it without end (3.6 GB in 5 seconds) until the system killed the app. | Both | High | Fixed | Found by the random-edit stress test. Engine patch in `TrackList::writeTuplet` (listed in `compat/ENGINE.md`) plus a native test; the stress test also stops any score over 4 GB. In the source of iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-036 | Add/Remove Instruments sheet cut off on Android tablets | While editing on a Galaxy Tab S7, the Add/Remove Instruments sheet doesn't fit on screen and the Remove Instrument controls at the bottom are cut off. | Android | High | Fixed | November 25, 2026 (IOS_CHANGES #138): on Android the sheet (and New Score's template sheet) never grows taller than the space left. Verified on the tablet emulator with the keyboard up; not checked on a real Tab S7. |
| BUG-038 | Android library buttons squeezed in tablet landscape | On Android tablets in landscape, the library header's Scan and Import buttons were squeezed to "Sca" and "Impor" (32 and 48 dp instead of about 101 and 114), with the gaps between buttons gone, while about 335 dp stood empty after the title. | Android | Medium | Fixed | November 25, 2026 (IOS_CHANGES #139): Skip ignores `layoutPriority`, so Android now lays the buttons over the title's trailing edge at their own width. Verified on the tablet emulator in landscape. |
| BUG-039 | Renaming a setlist does nothing | A user couldn't rename setlists: Rename Setlist showed the typed name, but after Rename the setlist kept its old name, with no error. | Both | High | Fixed | November 25, 2026 (IOS_CHANGES #140): closing the alert cleared the typed name before Rename ran. Fixed in `LibraryView.swift`; verified on the iPad simulator. Shared code; not run on Android. |
| BUG-040 | Crash when a score closes after editing a tuplet | Entering a note over a tuplet's only chord, then removing that tuplet's notes again (another tuplet, clearing the bar), freed the tuplet twice when the score was closed. | Both | High | Fixed | Found by the stress test. Engine patch in `Score::endCmd` (listed in `compat/ENGINE.md`) plus an AddressSanitizer test; also fixed the tuplet half of the October Goldberg finding (the rest is BUG-042). In the source of iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-041 | Crash editing a part after removing bars | With a part shown, removing bars left the part's selection in the removed bars, so the next edit there (adding text) crashed. | Both | High | Fixed | Found by the stress test. `deleteMeasures` deselects in every part; also fixed lost articulations on voice change and guarded `StaffLines::pagePos` (Play build 29 crash). In the source of iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-042 | Crash when a score closes after deleting grace notes | Deleting a range that held grace notes with articulations could remove an articulation twice, so closing the score freed it twice. Whether it happened depended on memory addresses, so it came and went. | Both | High | Fixed | From the October Goldberg paste replay. `deleteRangeAtTrack` skips what it already removed (listed in `compat/ENGINE.md`); AddressSanitizer test added. In the source of iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-044 | Crash when a score closes after time signature changes | In a score with a part view open, a tie running into a bar where the time signature changed could be removed twice by a later time signature change, so closing the score freed it twice. | Both | High | Fixed | Found by the stress test. `ScoreRange::read` unlinks the tie before removing it (listed in `compat/ENGINE.md`); the ASan replay closes cleanly. In the source of iOS 7.8.2 (24) and Android 1.5.4 (36). |
| BUG-045 | Crash after undo once a part has been opened | Undoing an edit made before a part view (or a part export) was first built changed only the full score; the part kept a copy linked to the deleted element, and a later note entry and undo crashed. | Both | High | Fixed | Found by the stress test. Undo history ends when a part is first built (`UndoStack::clearHistory`, listed in `compat/ENGINE.md`), so Undo greys out right after opening a part. Native test added. In the source of iOS 7.8.2 (24) and Android 1.5.4 (36). |

### Details of earlier requests

Write-ups kept from when these were open. All are done.

#### IOS-001 — Global score transposition

**Problem**

Changing the key currently requires more work than users expect. They want one action that transposes the full score rather than changing elements individually.

**Proposed outcome**

Add a global Transpose action, suggested for the More menu, that changes the key and transposes the whole score.

**Acceptance criteria**

- The user can choose a destination key or transposition interval.
- Notes, key signatures, and chord symbols are transposed consistently.
- The change is applied to the editable score and can be undone.

**References**

- Original feedback (Portuguese): “Falta uma opção de mudar o tom da música, e ele já transpor tudo.”
- A second user independently requested global transpose in the More menu.

**Implementation note**

The permanent transpose path also transposes key-signature changes later in the score, not only the opening key.

#### IOS-002 — Temporary transpose in View mode

**Problem**

A user may need to read a score in a different key during rehearsal or performance, but entering Edit mode and modifying the file is too disruptive.

**Proposed outcome**

Add a quick Transpose control in View mode. It should change the displayed key temporarily while leaving the original score file untouched.

**Acceptance criteria**

- Transpose is accessible without entering Edit mode.
- The user can choose a destination key or transposition interval.
- The displayed notation and chord symbols stay consistent with each other.
- The original score remains unchanged.
- The user can quickly return to the score's original key.

**References**

- Requested specifically as a view-only alternative to global, file-changing transpose.

**Implementation note**

View mode renders and plays a temporary transposed score while saving continues to use the original editable score. The key selector identifies the source key as “Original Key.” PDF, PNG, and printing share the displayed transposed presentation in View mode; MuseScore, MusicXML, MIDI, and audio exports continue using the underlying score.

#### IOS-003 — Preview a chord by tapping it

**Problem**

Users want to verify a chord by ear without starting playback for the entire score.

**Proposed outcome**

When a user taps a chord, provide a way to play a short audio preview of that chord.

**Acceptance criteria**

- A chord can be previewed without starting normal score playback.
- The preview uses the pitches represented by the selected chord.
- Previewing one chord does not unexpectedly change the score.
- Starting score playback stops any active chord preview first.

**References**

- Original feedback (Portuguese): “Ao clicar nos acordes eles poderiam tocar pra gente ouvir se o acorde está certo sem precisar dar play na música.”

**Implementation note**

Chord preview is available when selecting an existing chord symbol in Edit mode. It uses MuseScore's realized harmony notes and the owning instrument's playback setup; View-mode taps retain their navigation behavior.

#### IOS-004 — Reposition supported score elements by dragging

**Problem**

Users feel constrained when layout items are fixed in place.

**Proposed outcome**

Allow a sensible first group of movable score elements to be repositioned directly with drag gestures:

- Regular text, staff text, and system text
- Dynamics and expressions
- Tempo markings
- Markers, jumps, and rehearsal marks, including Coda, Segno, D.S., and D.C.
- Chord symbols

**Acceptance criteria**

- The listed item types can be moved with a direct drag gesture in Edit mode.
- New positions are saved with the score when appropriate.
- The engine determines whether the selected element is movable before enabling the gesture.
- Dragging refreshes the affected score area and preserves the selection.

**References**

- Original feedback (Portuguese): “Outra coisa seria poder arrastar os itens dos layout, que nada ficasse preso.”
- This first phase deliberately excludes notes, lyrics, and spanners, which need interaction rules of their own.

#### IOS-005 — Import multiple files at once

**Problem**

Importing score files individually is slow when a user wants to add a collection to ARIA.

**Proposed outcome**

Allow the document picker and share/import flow to accept multiple compatible files in one operation.

**Acceptance criteria**

- The user can select multiple supported score files at once.
- ARIA imports every valid selected file and reports any file that fails.
- One failed file does not prevent the remaining valid files from importing.
- Imported files appear in the library without requiring the flow to be repeated for each file.

**References**

- Original feedback (Portuguese): “E o mais importante, que desse pra enviar vários arquivos de uma só vez para dentro do ARIA.”

#### BUG-001 — Add Instruments actions move off-screen

**Reported behavior**

The Add Instruments window grows downward as instruments are selected. With nine selected instruments, the Cancel and Add Instruments buttons can fall outside the visible frame, and the user cannot scroll back to reach them.

**Root cause**

The iPad sheet placed every selected-instrument row in an unbounded vertical stack inside a fixed-height modal. Unlike the separate iPhone layout, that column did not have its own scrolling behavior.

**Expected behavior**

- Cancel and Add/Done remain visible regardless of the number of selected instruments.
- The iPad selected-instrument column scrolls within the fixed-height modal.
- Users can still remove and reorder selected instruments.
- The existing iPhone picker layout remains unchanged.

**Reference**

- Original feedback (French): “Quand je suis sur la fenêtre « Add Instruments », quand 7 instruments ou plus sont sélectionnés, tout défile vers le bas et à partir de 9 les boutons « Cancel » et « Add X Instruments » sont carrément hors du cadre et on ne peut pas remonter pour les atteindre.”
