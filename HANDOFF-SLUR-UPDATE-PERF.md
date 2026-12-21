# Handoff: slur crash, Play symbols, update prompt, Android speed

> **Out of date (checked December 21, 2026).** "Nothing is pushed" no longer holds: everything here was pushed
> after the December 16 history cleanup, and 1.6.4 shipped. BUG-059 is fixed and in every release since iOS 7.10.0
> and Android 1.6.4. For the current release state see `HANDOFF-RELEASE-DEC18.md`; for Android speed work,
> `MuseReaderAndroid/PERFORMANCE_HANDOFF.md`.

## Status, December 14, 2026 (second session)

Everything below is committed on `engine-4.7.8`, and `main` is fast-forwarded to it. Nothing is
pushed.

| Commit | What |
|---|---|
| `07c8e43aaf` | Engine: slurs left on removed or freed chords (BUG-059) |
| `43b879fe59` | Update banner, Play native symbols, Android engine start off the main thread |
| `621b1a7be3` | Android: reader and edit-mode panel shadows drawn as shapes |

- **Slur crash (BUG-059): done.** Three engine patches: `removeChordRest` (edit.cpp),
  `Spanner::setStartElement`/`setEndElement` leave the old chord's list (spanner.cpp), and the
  per-edit `repairStaleSlurAnchors` (cmd.cpp; moves only onto a chord and only forward, skips
  chords a command removed and put back). Write-up in `ENGINE.md`, results in
  `compat/README.md`, steps in `TO_TEST.md`.
  - The bug lives in memory during editing, never in the file: desktop rebuilds slurs from
    the file's positions. Aria's files were checked against unpatched desktop 4.7.6.
  - Check cost: median 0–1 µs, max 84 µs on goldberg (ASan), down from 38 ms.
  - Slur stress test (35 scores × seeds 1–4, 300 steps, ASan): 20 crashes with the patches
    turned off, 5 in slur code; 17 with them, none in slur code; repair ran 38 times.
  - Engine checks: round trip 890/892 both modes, layout 842/842, live drawing 377/380, fuzz
    seed 29 0 crashes both modes, ctest 9/10 (the failure is the same without the patches).
  - The other engine crashes found are older and logged as BUG-060 (two-note tremolo double
    free when a part is built is the most common).
  - Not done: upstream `1589c0f08b` (`isLostWith`) isn't in this clone and none of the crashes
    involve it. Desktop 4.7.7/4.7.8 aren't installed; the owner may update desktop to 4.7.8,
    after which the round trip runs against that.
- **Play debug symbols: done.** `bundleRelease` AAB has
  `BUNDLE-METADATA/com.android.tools.build.debugsymbols/arm64-v8a/libaria_engine.so.dbg`
  (317 MB) and the engine at 39.3 MiB. That AAB has the old engine; don't upload it.
- **Update banner: code done.** iOS typecheck passes. Still needs a real update test (Play
  internal app sharing; on iOS a build with `MARKETING_VERSION` below the store version).
- **Edit-mode graphics buffers (4c): done for the plain shapes.** Skip's `.shadow` draws a view
  twice into an offscreen layer; 34 panel shadows now use `ariaShapeShadow` /
  `ariaCapsuleShadow`. Medium_Tablet emulator, Goldberg: edit mode 86 → 63 scratch render
  targets (102.5 → 80.5 MB), mixer open 100 → 67 (139.5 → 80.7 MB); screenshots differ by at
  most 1.2% per pixel (comparisons in the git-ignored `promo/perf/`). `IOS_CHANGES.md` #169 and
  #170. Left as they were: text glow, pill row over a range, loading placeholder, fingering
  keypad, Duo stand panel, video export sheet.
- **Owner's rule:** speed measured on this Mac's emulator doesn't count; use it only for counts
  (buffers, memory held, recompositions). Speed needs a cloud phone.

### Store status and 1.6.4

- Android 1.6.3 (41) and iOS 7.9.2 (28) were approved and live as of the December 14 checks.
- **Owner's decisions (December 14):**
  - Keep saving scores that came in corrupted, as they are.
  - Desktop 4.7.8 installed next to 4.7.6.
  - One cloud phone run.
  - Push.

### Done in the third session (December 14)

- Pushed `engine-4.7.8` and `main` (`c7cbe69622`).
- **Android engine rebuilt** with the slur fix and the save check below.
  - All 133 engine functions `libAriaSkip.so` needs are defined in the APK.
  - A profileable release launches and opens Goldberg on the Medium_Tablet emulator.
- **Save check** (`score_render_open_save.cpp`, `score_render_private.cpp`):
  - When a score opens, the bridge records whether it already had corrupted bars.
  - If a score that opened clean is corrupted at save time, it logs
    `Aria corruption guard: edits corrupted a clean score` with the issues, once per session.
  - The save still goes ahead: refusing it would lose the user's work, and desktop opens such
    a file with its "corrupted" prompt.
  - The scan takes 2.5 ms on Goldberg on the Mac.
- **Desktop 4.7.8** is installed as `MuseScore 4.7.8.app` beside `MuseScore 4.app` (4.7.6). It
  is the official notarized MuseScore build.
  - Round trip against 4.7.8: 890/892 in both modes, the same two `lyrics` changes, no
    crashes.
  - `roundtrip_475.py --mscore` takes the path. The report still says "4.7.5" in its labels.
- **Fuzz seed 29** found 2 crashes: `arpeggio-3` seed 29006 and `guitarDive-1` seed 29024.
  - Both also crash on 1.6.3's engine, so they're older, not caused by today's work. They're
    logged in BUG-060.
  - The `guitarDive-1` one crashes while **saving** (writing a guitar bend's spanner). It's the
    one to fix next, since Aria autosaves.
- **iOS update banner:** the version compare was run against the live App Store lookup (7.9.2,
  minimum iOS 17). 7.9.1 would get the banner; 7.9.2 and 7.10 wouldn't.
- **Cloud phone, Galaxy A35 5G** (7 minutes, at most $1.05). Profileable sideload builds of
  1.6.3's app code and the 1.6.4 candidate, both on the new engine:

  | | 1.6.3 app | 1.6.4 candidate |
  |---|---|---|
  | Cold launch (3 runs) | 1133 / 784 / 759 ms | 854 / 763 / 748 ms |
  | Open Goldberg | 7.73 s | 7.49 s |
  | Edit-mode entry, janky frames | 11 of 11, then 15 of 16 | 14 of 40, then 15 of 15 |
  | Graphics memory after entering edit mode | 95 / 122 MB | 91 / 118 MB |
  | Graphics memory, mixer open | 106 MB | 128 MB, then 95 MB (noisy) |

  - Nothing got worse, and the screens look identical.
  - On this phone, the shadow change makes no difference beyond the noise. The emulator's
    22–59 MB savings don't show up here.
  - Entering edit mode is still slow on both (slow UI-thread frames, 50–90 ms median). That is
    the real speed target.

### Since then (December 14, evening)

- **Backup bug fixed (BUG-061), committed with the A38 results.** Another agent spotted it by
  reading the code, and it was confirmed in `ScoreReaderStateAutosave.swift`.
  - The bug: the backup of a score that opened with a warning was marked done before the copy
    ran, and a failed copy didn't stop the save.
  - Now a failed backup stops the save with a retryable message, in 12 languages.
  - Covers all four save paths (autosave, Retry, close, `saveEdits`).
  - iOS typecheck: 0 errors, 72 warnings (the baseline).
  - Details in IOS_CHANGES #171; device steps in TO_TEST.md. The automated test wasn't added,
    because it needs a full Xcode test build.
- **Budget phone, OPPO A38** `OP5759L1/34` (Helio G85, 4 GB; stands in for the A18 behind most
  freezes). Run with the owner's OK, about 5 minutes, at most $0.74; about $0.66 of the $3.50
  budget is left. Same two APKs and steps as the A35 run:

  | | 1.6.3 app | 1.6.4 candidate |
  |---|---|---|
  | Cold launch (3 runs) | 1490 / 971 / 876 ms | 1172 / 1008 / 887 ms |
  | Open Goldberg (import, then open) | 14.50 s | 15.04 s |
  | Edit-mode entry 1: janky frames, 90th / 99th percentile | 18 of 29, 150 / 1000 ms | 14 of 33, 250 / 1300 ms |
  | Edit-mode entry 2 | 14 of 49, 150 / 450 ms | 13 of 52, 101 / 450 ms |
  | Graphics memory after each edit-mode entry | 183 / 194 MB | 181 / 196 MB |
  | Graphics memory, mixer open | 191 MB | 198 MB |

  - Nothing got worse beyond the noise, no crashes, and the mixer and edit screens look the
    same.
  - Opening Goldberg takes twice as long as on the A35 (15 s against 7.5 s); most of it is the
    live render open (11 s).
  - The first edit-mode entry has single frames of 0.7–1.3 s here. That is close to a freeze
    for the user, and the same on both builds, so it's the speed target on budget phones too.

### ANR review (December 14, Play Console, last 28 days)

User-perceived ANR rate 0.50% (bad-behaviour line 0.47%). 15 issues, 22 events. 1.5.4: about 9
of about 1,000 sessions (0.87%). 1.6.3: 1 of about 200 (0.52%, too few sessions to judge).

| What the main thread was doing | Events | Versions | Devices | Status |
|---|---|---|---|---|
| Building reader/editor views: `ScoreReaderChromeBar.<init>`, `ScoreReaderView.Evaluate`, `ScoreReaderWidePitchKeyboard.frame`, `_Text.Render`, `EnvironmentValues` | 5 | 1.5.4 | Oppo A18 | Open: the latency work |
| Converting Swift values to Java (SwiftJNI `toJavaObject`, `JClass.create`) | 3 | 1.5.4 | Oppo A18 | Open: same |
| Idle (`nativePollOnce`) or IME focus change; stuck just before | 4 | 1.5.4 | Oppo A5x, A18 | Unclear |
| Waiting for the engine to start (`call_once`) | 2 | 1.2.3, 1.4.0 | Redmi Note 9S, Oppo A3x | Fixed (1.6.4 finishes it) |
| Copying bundled files (`AriaAssets.path`/`extract`) | 2 | 1.2.3, 1.5.2 | Honor X5b Plus, unknown | Fixed in 1.6.3 |
| Laying out the first screen at launch (`StackLayouts.measure`, text measuring) | 1 | 1.6.3 | Galaxy A05 | New, see below |
| Adreno GL driver | 1 | 1.4.1 | realme | Unclear |

- Nothing waited on the engine except the two `call_once` cases from old versions.
- The 1.6.3 one (Galaxy A05, Android 14) came at launch. The main thread was doing an ordinary
  layout pass. At the same time the engine thread was loading its fonts
  (`EngravingFontsProvider::loadAllFonts` → `QFontDatabase::ensureFontDatabase` → FreeType on
  every file in `/system/fonts`, set by `QT_QPA_FONTDIR` in `aria_engine_android.cpp`).
  `AriaAssets` was copying a file, and the RenderThread was compiling shaders. That's a startup
  pile-up on a budget phone, not a single slow call.
- So the 1.5.4 cluster is the main thread building views on the Oppo A18 class (Helio G85,
  4 GB): the same work the edit-latency changes cut down. 1.6.x already has the December 7
  rebuild cuts, but there aren't enough sessions yet to show it.
- Already fixed, by release (checked against tags): 1.5.2 has the busy look after 200 ms
  (`371e6a4671`), shape shadows, JNI ID cache, baseline profile, autosave skip, early page
  bitmaps, and keeping bundled files across updates. 1.6.1 has the pitch-edit rebuild cuts
  (mode bar, palette, duration row, undo/redo, arrows; `e2b130a9f1`). 1.6.3 has bundled files
  prepared off the main thread. The 1.6.4 candidate adds engine start off the main thread.
  The playback clock has been kept out of the reader since October.
- Top bar (checked on the emulator after the review, IOS_CHANGES #172): it already didn't
  rebuild on most edits. Only the first edit after playback was prepared changed
  `playbackState`, and #172 removes that. Two rebuilds are left on that first edit, from the
  title switching from the file name to the score's title. The emulator now has a debug
  build with Goldberg.
- Still open: the slow first edit-mode entry; the engine scanning every system font at start;
  the 15 s Goldberg open; about 1 GB of memory after edits on 4 GB phones.

### Next

1. **1.6.4 release:**
   - "The usual" What's New notes and the version bump.
   - Rebuild the release AAB. Gradle's build folder last built the 1.6.3-code comparison APK;
     sources are back to HEAD.
   - Symbol check, launch, then upload.
   - iOS: the Xcode archive rebuilds the render core. Its build folder was cleared, so the first
     archive builds it from scratch.
2. **Slow first edit-mode entry** (0.7–1.3 s frames on the A38, 50–90 ms median on the A35),
   and the 15 s Goldberg open on budget phones. Speed is measured on cloud phones only.
3. **Update banner, real test:** Play internal app sharing with a lower version code, or an
   older Play build. Needs the owner.
4. **Save crash** on `guitarDive-1` seed 29024 (BUG-060). Aria autosaves, so this comes first
   among the engine crashes.
5. BUG-056 leftovers: `updateLineAttachPoints` layout crash on one file (1.5.1), uncaught
   MusicXML exception in `aria::openSession`.
6. BUG-060 engine crashes, starting with the two-note tremolo double free.

The Medium_Tablet emulator now has a sideloaded release build (upload-key signed; the Play
build was uninstalled with the owner's OK) with only `goldberg.mscz` in its library.

The notes below are from the first session.

Work toward the next release after Android 1.6.3 (41) and iOS 7.9.2 (28). (First session: nothing
was committed then; it was paused because the disk was low.)

## Owner's rules for the slur fix

- A score that works in Aria must never crash desktop MuseScore 4.7.6, 4.7.7 or 4.7.8. Guard
  in Aria, but never save a file desktop can't open.
- Don't fix MuseScore upstream; Aria-only patches are fine (document them in `ENGINE.md`).
- The check must not slow down editing.

## 1. Slur crash (Play, Android 1.6.3, Galaxy S25 FE)

**Crash.** The app crashed after switching back to the full score:
`setActivePartIndex` → relayout → `ChordLayout::checkStartEndSlurs` →
`SlurTieLayout::computeUp` (`slurtielayout.cpp:2612`). A slur's end chord had been freed.

**Cause.** This is a real MuseScore bug. Some edits set a slur's ends directly, so the chord's
`startingSpanners` list misses the slur. When `Score::removeChordRest` removes the chord, it
only removes the slurs on that list. The master slur keeps the removed chord. Aria clears undo
when a part is first built, which frees that chord, and the next layout reads freed memory.

**Reproduce (before the fix).** Run the ASan fuzz on `vtest/scores/slurs-2.mscx` with seed 1,
300 steps, check every 100. The tuplet edit at step 228 leaves the slur behind; a later paste
double-frees it.

**Fix (uncommitted):**

- `src/engraving/editing/edit.cpp`, in `removeChordRest`: also take every slur or trill whose
  start element is the chord, found through `spannerMap().findOverlapping` at the chord's tick.
- `src/engraving/editing/cmd.cpp`, `Score::repairStaleSlurAnchors(bool checkWholeScore)`:
  - Called in `endCmd`, in the branch that isn't a rollback, after `keepTupletsStillInUse`.
  - It now only looks at chords and rests the current command removed, plus those owned by
    the redo history that `endMacro` is about to free. An edit that removes no chord returns
    at once.
  - A stale end moves to the chord or rest now at the same tick and track, undoably.
  - If there's none, the slur is unlinked and removed, undoably.
  - Nothing is read through a stale pointer.
- `src/engraving/editing/editmeasures.h`: adds `firstMeasure()` / `lastMeasure()` accessors.
- `src/engraving/dom/score.h`: declaration.
- `sandbox/engraving/score_render_open_save.cpp`, in `setActivePartIndex`: before clearing
  undo, runs one command with `repairStaleSlurAnchors(true)`, which checks the whole score.

**Timing.** The *first* version compared every slur against the whole score after every edit,
measured in the ASan build (an upper bound):

| Score | Median | Max |
|---|---|---|
| `Fugue_1` | 3 µs | 17 µs |
| `Brassed_Up` | 11 µs | 42 µs |
| `Dawn` | 315 µs | 2.5 ms |
| `goldberg` | 182 µs | 38 ms (95th percentile 17 ms) |

Full scans were common because MuseScore leaves `tick2` stale on healthy slurs. That is why I
rewrote the check to look only at removed chords. **The rewritten version has not been built
or timed yet**; the rebuild was stopped for disk space.

**Verified:**

- With the first version, the slurs-2 seed 1 replay had no ASan errors.
- Its checkpoint results matched the run from before the fix (6 differences that were already
  there).

**Stress run.** 25 slur scores, ASan. It found other crashes, and some runs used a binary that
predates the fix or was being rebuilt, so all of them need re-running on the new build:

| Score and seed | Error |
|---|---|
| slurs-2-1 | use-after-free (the one above, now fixed) |
| slurs-3-2 | use-after-free |
| slurs-10-4 | use-after-free |
| Brassed_Up-4 | use-after-free |
| Dynamic_Strings-1 | buffer overflow |
| Dynamic_Strings-3 | buffer overflow |
| slurs-30-3 | buffer overflow |
| slurs-1-4 | buffer overflow |
| staff-scaling-1-2 | null pointer (SEGV) |

The stacks and the stress script were saved to the session notes folder
(`slur-fix-artifacts/`).

**To do, in order:**

1. Rebuild `build-aria-475-asan` (`score_render_fuzz`, `score_render_resave`).
2. Replay slurs-2 seed 1.
3. Time the rewritten check on the four scores (seed 7, 150 steps).
4. Re-run the crash list above and triage which are new, which are fixed, and which are
   already in `ENGINE.md`.
5. Make the repair path actually run. Grep for "Aria: moving a slur" / "Aria: removing a
   slur"; it hasn't run yet.
6. Check desktop opening:
   - Save files after slur-heavy edits (including repaired slurs) and open them in desktop
     MuseScore **4.7.6**, the version installed in `/Applications`.
   - Use `fuzz_edits.py` desktop check / `roundtrip_475.py --resave-bin`.
   - 4.7.7 and 4.7.8 aren't installed.
7. Run the full engine checks from `sandbox/engraving/compat/README.md` and compare them with
   the last results:
   - roundtrip 890/892 (both modes)
   - layout 842/842
   - stale sweep 376/380
   - ctest
   - fuzz seed 29 (both modes)
   - Note: `build-aria-475-host` no longer exists. Build it or point the scripts at the ASan
     build.
8. Consider cherry-picking upstream 4.7-branch commit `1589c0f08b` (`isLostWith` must not read
   the destroyed item).
9. Add an `ENGINE.md` entry, a backlog bug row and TO_TEST steps.
10. Before release, rebuild the Android engine (`build-render-core.sh`, then `build-engine.sh`)
    and the iOS render core.

## 2. Native debug symbols for Play (done; AAB check left)

**Change.** `MuseReaderAndroid/Aria/Android/app/build.gradle.kts`:

- Sets `ndkVersion`.
- Packages the *unstripped* `libaria_engine.so`.
- Keeps every library's symbols except the engine's (they're listed by name).
- Release builds set `ndk.debugSymbolLevel = "FULL"`.

**Verified on a release APK.**

- The engine inside is 41 MB, stripped as before.
- `libaria_engine.so.dbg` is extracted (333 MB, about 90 MB zipped).

**To do.** Run `bundleRelease` and check that the AAB has `BUNDLE-METADATA` debug symbols and
the engine at about 41 MB (`inspect-play-bundle.py`).

## 3. "Update available" banner (code done)

**Files:**

- New `App/AppUpdateChecker.swift`, shared with Android; listed in `ios-shared-sources.txt`.
- New Android `AriaAppUpdate.kt`, using Play In-App Updates (IMMEDIATE flow) with a store-link
  fallback.
- `MuseReaderAppModel.swift`: checks once per launch.
- `LibraryView.swift`: bottom banner `AppUpdateBanner`. It hides per version once closed.
- 2 new strings in all 12 catalogs.

**Platforms.**

- iOS: uses the App Store lookup and respects `minimumOsVersion`.
- Android: compiles (it is in the release APK built today). The banner stays hidden on a
  sideloaded install, which is correct.

**To do:**

- Run the iOS typecheck.
- Test with a real update: Play internal app sharing, or an older build installed from Play.

## 4. Android speed

### 4a. Engine start off the main thread (done)

`ScoreSessionService.swift`: on Android, `initializeRenderRuntimeIfNeeded` now runs on the
background task instead of `MainActor`.

### 4b. Profiling (findings only, no changes yet)

Emulator `Medium_Tablet`, release APK with Compose tracing, opening `goldberg.mscz`:

- **Opening.** 60 frames over 32 ms (4.5 s in all).
  - The biggest main-thread item is `postAndWait` inside draw (1.4 s). That is the main thread
    waiting on the RenderThread, which spends 4.1 s in `waitForBufferRelease`. This is likely
    emulator GPU back-pressure, so confirm on a real phone before acting on it.
  - Compose: `GeometryReader.Render` 197 ms, `ScoreReaderView.body` 110 ms, page surfaces
    (`ZoomableImageView`, `ScoreReaderPageSurface`) about 60–100 ms over 50 calls,
    `LibraryScoreCard` 97 ms.
- **Entering edit mode.** 12 frames over 32 ms (1.1 s in all; the worst is 288 ms).
  - `AndroidReaderObservationContent` 47 ms; `ScoreReaderNoteEntrySurface` 40 ms.
  - Shader compile 31 ms; `ForEach.Evaluate` 57 ms; text measuring.

**Next.**

- Trace on a real mid-range phone (cloud phone, about $3.50 of budget left) to separate the
  emulator GPU from real cost.
- Then look at `GeometryReader` use in the reader and at what recomposes when entering edit
  mode.

The trace SQL queries are in the notes folder.

### 4c. Edit-mode graphics buffers

Not started.

## Disk

About 6.5 GB free after I deleted my scratch files. The largest folders I made or use are
`MuseReaderAndroid/Aria/.build` (12 GB) and `build-aria-475-asan` (2 GB). I deleted neither;
the ASan build is needed for the slur work.
