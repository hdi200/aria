# Handoff: Android edit latency, round 3 (Nov 27, 2026, ~12:40)

Do not commit this file (local notes).

> **Out of date (checked December 14).** The busy-flag decision below was made and shipped:
> `371e6a4671` (Nov 28, in 1.5.2) dims the controls only after 200 ms on Android. Step 2 is
> done for the mode bar, palette, duration row, undo/redo and arrows (`e2b130a9f1`, Dec 7, in
> 1.6.1), but not for the top bar (`ScoreReaderChromeBar`). For the current status, see
> `HANDOFF-SLUR-UPDATE-PERF.md` ("ANR review").

## Done and committed (nothing pushed)

- `6a257f9000`: shape shadows, JNI ID cache, baseline profile, autosave skip. Galaxy A35 note tap
  → note on screen 728 → 497 ms cold, 606 → 421 ms warm.
- `64db5d2d10`: page bitmap started straight from the engine result
  (`renderPageForDisplay`, `AndroidEarlyPageRaster`) + `ariaAndroidReuse` on palette buttons and
  mode-bar labels. 464 → 396 ms cold (−15%), 431 → 356 ms warm (−17%). Button reuse alone saved
  only ~7% main-thread frame time; the early page gave the gain.
- Docs updated (local, git-ignored): `MuseReaderAndroid/docs/archive/GALAXY_A35_EDIT_PROFILE.md`,
  `PERFORMANCE_HANDOFF.md`, `IOS_CHANGES.md` #149/#150, `DEVICE_LAB_COSTS.md`. `TO_TEST.md` has the
  device checks for both commits (not run yet).

## In progress (uncommitted): find what rebuilds after each note

Owner asked for: (a) measure which views rebuild, (b) step 1 = make fewer views react to each
change, (c) step 2 = skip-if-unchanged boundaries, then before/after on the A35 **and on one
low-end and one high-end phone** (new tap coordinates needed per phone: screenshot first;
`tools/lat-run.sh` is A35-only). Owner rule: **the user experience must stay the same.**

Uncommitted tooling (keep it; zero cost in normal builds):
- `-PariaComposeTrace` in `app/build.gradle.kts`, `app/compose-trace.pro` (`-dontoptimize`,
  because Compose's R8 rules strip trace calls), `app/src/composeTrace/kotlin/AriaComposeTrace.kt`
  (a `CompositionTracer` that writes `android.os.Trace` sections), and a reflection hook in
  `Main.kt` `onCreate` behind `BuildConfig.ARIA_COMPOSE_TRACE`. Timings from this build are
  inflated; use it for attribution only.
- `release-local/latency-ab/tools/recompose.py` and `recompose-owners.py TRACE TAPS SKIP WINDOW_MS`.
- Trace build: `release-local/latency-ab/trace-apk/`; traces in `results-trace/` (the 128 MB
  ring buffer wrapped and lost the first 4 note taps, so 8 note taps remain: use
  `recompose-owners.py results-trace/tr-warm.pftrace 8 0 600`).

**Finding (A35, per note tap, traced):** restarted sections and their share of rebuild time:
note-entry panel `ScoreReaderNoteEntrySurface` 1.9× (~54%), top bar `ScoreReaderChromeBar`
1.9× (~12%), mode bar `ScoreReaderModeToolbar` 1.9× (~11%), page list `ScoreReaderPageCanvas`
2.8× (~15%). All are wrapped in `AndroidReaderObservationScope` (`ScoreReaderView.swift`
~478, 510, 1027, 1036).

**Cause:** `readerState.isEditingActionInFlight` goes true when a note is queued
(`performEditingAction`, `ScoreReaderStateEditing.swift` ~2229) and false ~15 ms later, but on
Android the false lands only after the first ~100 ms frame. So the first frame after every note
is drawn with the palette, keyboard, undo/redo, arrows and Done disabled and dimmed (0.38–0.45
opacity): probably a ~130 ms grey flash per note (inferred from trace timing, **not yet seen on
screen**). iOS never shows it. This flag is why those three sections rebuild twice per note.

**Open decision (owner was asked, no answer recorded):**
1. Android: show the busy look only if an edit takes > ~200 ms (recommended; matches iOS,
   long operations unchanged, iOS code path unchanged), or
2. keep exactly as today, or
3. first confirm the flash on screen (screen-record note entry on the A35).
Ask again before changing it. Note: some actions guard on `!isEditingActionInFlight` and return,
others queue; with option 1 a tap during a short edit reaches the action instead of hitting a
disabled button (queued ones then run, guarded ones are ignored as before).

## Next steps

1. Get the owner's answer on the busy flag; implement under `#if os(Android)`.
2. Step 2: `ariaAndroidReuse` boundaries around whole sections whose inputs don't change during
   note entry (top bar, mode bar), with complete keys including layout inputs (size class,
   rotation, Duo pose); skip sections that animate.
3. Rebuild the trace APK, re-run, confirm the rebuild counts drop.
4. Normal profileable build (no `-PariaComposeTrace`), A35 before/after/before/after with
   `tools/lat-run.sh` ("before" = `latency-ab/pass2-apk/`, commit `64db5d2d10`), then one low-end
   (e.g. Moto G Play `fogona/34`) and one high-end phone, each needing its own tap coordinates.
5. iOS typecheck (baseline 0 errors / 72 warnings), screenshot comparison, `TO_TEST.md` steps,
   docs, commit with numbers (no Claude co-author line, no `/Users` paths).

## Housekeeping

- Log reservation `5qrex1fldu6pa` (A35, 12:31:34–12:37:43 EST, ~6 min, ≤ $0.90, verified
  FINISHED) in `DEVICE_LAB_COSTS.md`; today's total then ≈ 65 min (≤ $9.75). No rental is open.
- Mac disk is tight (~4.5 GB free); gzip traces after analysis.
- The `aria:touch-down` Kotlin marker never reaches traces; `latency.py` uses the system's
  `deliverInputEvent eventTimeNano` instead.
