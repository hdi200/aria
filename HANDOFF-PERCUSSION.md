# Handoff: drum pad entry (branch `percussion-entry`)

> **Finished (checked December 21, 2026).** The `percussion-entry` branch is merged into `main` and pushed, and the
> drum pad shipped (Android since 1.5.2, iOS by 7.10.0). The `../MuseScore-percussion` worktree no longer exists.
> Later drum work: BUG-077 (drum-only scans) and IOS-077 (voice button), in iOS 7.11.0 and Android 1.8.0.

Do not commit this file (it has local paths).

## Where things are

- Worktree: `../MuseScore-percussion` (beside this checkout), branch `percussion-entry`. Main checkout is untouched; other sessions use it, so don't switch its branch.
- Committed: `432d670f19` "Enter drums from a drum pad on percussion staves (first pass)". Not pushed, not merged.
- `MuseReaderiOS/Aria.xcodeproj/project.pbxproj` has a local-only change pointing the simulator engine build at its own temp folder, `musescore-score-render-core-simulator-percussion`. **Never commit it**; `git checkout` it before merging.
- Demo score, screenshots and the generator script are in the main checkout's git-ignored `promo/percussion-entry/`.

## What works (first pass, committed)

- On a percussion staff the piano keyboard is replaced by `ScoreReaderDrumPad` (Views/ScoreReaderDrumPad.swift), at the keyboard's height (phone 86 pt, landscape and iPad 92/122 pt). The pads are the instrument's own drum set in desktop percussion-panel order (panelRow, panelColumn, then pitch), poured column by column into two scrolling rows, or one row of tall pads for small kits.
- Engine `insertDrumNotesAtCursor(pitches, addToCurrentChord)` in `sandbox/engraving/score_render_edit_commands.cpp`: each drum goes to its drum-set voice. Drums struck together become one chord per voice at the same beat. Chord mode adds to the selected or last beat. The edit state carries `drumPads` and `activeDrumPitch`.
- Rest entry, staff taps and the tap preview work on drum staves. Drum notes report no accidental.

## Second commit: 5969c57df6 (November 25, evening)

"Drum pad: add to the selected beat, keep the cursor moving". Not pushed, not merged.

- Select mode (owner's spec, Nov 25, later commit): with a drum note selected, a pad in the **same voice changes
  that note** into the drum; a pad in **another voice puts the drum on that beat in its own voice**. The tapped note
  is selected, note input turns on **in that drum's voice**, and entry continues from the next beat. Engine
  `enterDrumsAtSelectedNote`; it calls `continueNoteInputAfterChord` **after** `score->select(...)`, because
  `Score::select` moves the input cursor onto the selected chord.
- **Add key instead of Chord on drum staves** (owner's choice, Nov 25): the accidental buttons and the Chord toggle
  are replaced by an "Add to beat" key that works like iPhone Shift (`ScoreDrumAddMode` off/once/locked,
  `tapDrumAddKey`, double-tap within 0.4 s locks). Armed, pads show a "+" and a tap adds to the selected or last
  entered beat in the drum's kit voice (`insertDrumNotesAtCursor(addToCurrentChord: true)`). A long press on a pad
  (0.45 s) adds too, like Shift-click in desktop MuseScore. Shown in all toolbar layouts (iPad row, phone landscape,
  phone portrait grid) and the iPad floating palette; pitched staves are unchanged.
- **Pads are Buttons again.** The earlier `DragGesture(minimumDistance: 0)` pads stopped the strip from scrolling.
  The "dropped fast taps" that motivated it were the engine cursor bug; Buttons take four taps 150 ms apart fine.
- **Drum preview sound:** `NativeNotePreviewController` ignored the bank, so drum kits (MuseScore bank 128) played
  melodic program 0, a piano. Bank >= 128 now loads the SoundFont's percussion bank. **Android's
  `AndroidNotePreviewWorker` has the same bug** and needs the same change in the Android pass.
- `replaceSelectedDrumNote` was deleted; `enterDrumsAtSelectedNote` replaces it.
- Fast taps: not dropped. Four taps 110 ms apart gave four engine commands and four notes. The old
  "4 taps, 2 notes" came from the cursor bug (commands ran but changed nothing, child count 0).
- Temporary ARIA-DRUM logs are removed. Typecheck: 0 errors, 72 warnings (baseline).
- Verified on the iPhone 17 Pro sim: select-mode add (bar 1 beat 4, bar 2 beat 2), next tap continues on
  the next eighth, 4 fast taps, chord mode (hi-hat + kick stacked on the last beat). Not re-checked on the iPad.
- The demo score on the iPhone sim now has the test edits in bars 1 and 2.

## Build and run

- Simulators: iPhone `56CE64A5-F9D7-469C-8293-AF50D4B634BC` (the user watches this one), iPad `0669164A-B17F-4355-BCA5-0A54291D41CA`. Bundle id `com.hdi200.ariascore`. The score is "Untitled score" (title Rock Groove) in the library.
- Fresh SwiftPM resolution fails (download.onnxruntime.ai certificate error), so reuse a resolved cache with `-clonedSourcePackagesDirPath <cache> -disableAutomaticPackageResolution -skipPackageUpdates`. The cache used was in that session's scratchpad (`spm`, ScannerCore 0.1.26). If macOS has purged it, `cp -cR` the `SourcePackages` folder of another resolved DerivedData.
- Build from `MuseReaderiOS/`: `xcodebuild -project Aria.xcodeproj -scheme Aria -configuration Release -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' ARCHS=arm64 ONLY_ACTIVE_ARCH=NO -derivedDataPath <scratch>/dd -clonedSourcePackagesDirPath <cache> -disableAutomaticPackageResolution -skipPackageUpdates build`. Then `xcrun simctl install <udid> <dd>/Build/Products/Release-iphonesimulator/Aria.app`. An incremental build takes about 3 minutes.
- Swift typecheck baseline: 0 errors, 72 warnings (flags in memory `swift-typecheck-flags`).
- The disk is nearly full (about 3 GB free). Keep builds incremental.

## Still to do before merging to main

- Engine sweeps and compat checks (`sandbox/engraving/compat/README.md`). The host build `build-aria-475-host` in the main checkout is configured for the main source tree, so build a separate host dir for this worktree or run the checks after merging.
- Android: the Skip app needs `insertDrumNotesAtCursor` and `enterDrumsAtSelectedNote` in its session and JNI, and a `libaria_engine` rebuild. Log the iOS edits in `MuseReaderAndroid/IOS_CHANGES.md`.
- Known gaps: hearing a chord plays only the voice-1 drums, pressing several pads at once isn't supported.
- Commit rules: no Claude co-author trailer, no local paths in git, and don't commit `project.pbxproj`.
