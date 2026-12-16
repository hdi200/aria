# MuseScore 4.7.x round-trip check

Aria users move scores between the iPad and desktop MuseScore Studio. The current
stable desktop release is 4.7.8, which uses file format 4.70 (as 4.7.5 to 4.7.7 do). Aria's engine is
MuseScore 4.7.8 plus a few Aria patches (see ENGINE.md), and every save has to come
back to 4.7.5 intact. This check proves that on a corpus of scores. Run it after any
engine change or upstream merge.

## Which checks to run

Every run from October to December 2026 gave the same results: round trip 890/892, layout 842/842,
MusicXML 891/892, playback 874/892, live drawing 376–377/380. Run each check only when the change
can affect what it covers:

| Change | Run |
| --- | --- |
| Any engine or writer change | Native tests (`ctest`) and the default round trip |
| Moving to a new MuseScore release tag | Everything below, including `--direct` |
| Layout, fonts, style or page setup | `layout_compare.py` |
| Edit commands, undo, or when edits relayout | Live drawing (`compare_stale_renders.py`) and a short fuzz run (`--scores 40 --steps 150`) |
| MusicXML import or export | `musicxml_export_sweep.py` |
| Playback, MIDI, tempo or repeats | `playback_sweep.py` |
| Swift, Kotlin, UI or docs only | None of these |

Fuzz crashes go in the backlog (BUG-060) unless they can damage a saved file.

## What it does

For each score it compares two paths that both end with a MuseScore 4.7.5 save:

- **ref**: 4.7.5 opens and saves the score, then does it again.
- **cand**: Aria opens and saves the score (its real `ScoreRenderSession` save
  path), then 4.7.5 opens and saves it.

MuseScore's own quirks cancel out, because 4.7.5 is not perfectly stable when it
re-saves its own files. Any remaining difference is something Aria lost or
changed. It also flags files that 4.7.5 refuses to open, and tags 4.7.5 silently
drops from Aria's file.

By default Aria starts from a copy that 4.7.5 has already saved, which is what a
4.7.5 user actually has. `--direct` hands Aria the original file instead, which
also tests how Aria reads older formats.

## Run it

```bash
# one-time configure (Mac host build, separate from the iOS render-core outputs)
cmake -S sandbox/engraving -B build-aria-475-host -G Ninja -DCMAKE_BUILD_TYPE=Release -DSCORE_RENDER_BUILD_TESTS=ON \
  -DQt6_DIR=$HOME/Qt/6.11.0/macos/lib/cmake/Qt6 -DSCORE_RENDER_QT_HOST_ROOT=$HOME/Qt/6.11.0/macos

cmake --build build-aria-475-host --target score_render_resave
python3 sandbox/engraving/compat/roundtrip_475.py            # vtest + Aria templates + fixtures
python3 sandbox/engraving/compat/roundtrip_475.py ~/some-scores --direct
```

It needs desktop MuseScore Studio (4.7.6 since November 2026) at `/Applications/MuseScore 4.app`; use `--mscore`
to point elsewhere. The report goes to `build-aria-475-host/roundtrip/report.md`,
and the exit code is non-zero if any score changed.

`fixtures/` holds scores that each exercise a known 4.7-only feature, such as the
"pitch names, no accidentals" notehead schemes added in MuseScore 4.7.

## Stand-in fonts (November 25, 2026, desktop 4.7.6)

After bundling the stand-in text fonts (`sandbox/engraving/fonts/`): round trip 890/892
(the same `lyrics-15`/`lyrics-16`) and layout 842/842 pixel-identical, as before. The build
Mac has Arial, Times New Roman and Arial Black, so stand-ins only apply to fonts it lacks.

## Slur crash fix (December 14, 2026, desktop 4.7.6)

After the slur patches (`ENGINE.md`, "Slurs left on removed or freed chords"): round trip 890/892
default and `--direct` (the same `lyrics-15`/`lyrics-16`), layout 842/842 pixel-identical, live
drawing 377/380 (one better: the three left are `create-pickup-part-changed` and the two
`time-signature-*-changed`), fuzz seed 29 0 crashes in both modes. (A rerun later that day had 2 crashes, `arpeggio-3` and `guitarDive-1`; both also crash on 1.6.3's engine, so they're older. See BUG-060.) ctest 9/10: the
`score_render_fuzz_Dynamic_Strings.mscx` stale check at step 40 fails the same way with the
patches turned off. Fuzz seed 29 plain mode leaves 6–7 final scores that desktop reports as
corrupted (bars too long after random edits), with or without the patches (BUG-060).

## Results with the 4.7.8 engine (December 8, 2026, desktop 4.7.6)

Every per-score result is the same as with the 4.7.7 engine: round trip 890/892 default and
`--direct` (the same `lyrics-15`/`lyrics-16`), playback 874/892, layout 842/842
pixel-identical, MusicXML 891/892 (`timesig-3` fails on desktop's reference path).

## Results with the 4.7.7 engine (November 21, 2026, desktop 4.7.6)

Every per-score result is the same as with the 4.7.6 engine (after the November 17 crash
fixes): round trip 890/892 default and `--direct`, playback 874/892, layout 842/842
pixel-identical, MusicXML 891/892 (`timesig-3` fails on desktop's reference path). 4.7.7's
Big Band, Jazz Combo and Bluegrass Band templates, which use the new
`double-bass-plucked` instrument, round-trip unchanged through desktop 4.7.6.

## Results with the 4.7.6 engine (November 3, 2026, desktop 4.7.6)

- `roundtrip_475.py`: 890 of 892 identical, default and `--direct`; only `lyrics-15`/`lyrics-16`
  differ, as below.
- `layout_compare.py`: 842 of 842 same page count and pixel-identical page 1.
- `musicxml_export_sweep.py`: 891 of 892 same; `timesig-3` fails on desktop's reference path.
- `playback_sweep.py`: 874 match. 17 `rpn-bend-risk` (bend and glissando scores, the documented
  RPN export-option difference) and one `tempo` difference in `stacking-order.mscz` (voltas,
  repeats, a jump and an accelerando): Aria's tempo map after the repeat differs from desktop's.
  Same count as with the 4.7.5 engine (874 of 892), so not new in 4.7.6.

## Known differences (baseline, September 2026, 4.7.5 engine)

Default run: 890 of 892 identical. The remaining two are `lyrics-15` and `lyrics-16`,
and Aria's file is the correct one. Their 4-bar Piano part carries a stale 32-bar
multimeasure rest from the original test file. Desktop writes it back untouched
because it never lays out a part it has not displayed. Aria lays out every part
before saving, so the impossible rest is dropped, as desktop also does once the part
is opened.

`--direct` run: 890 of 892 identical (the 5.0 development engine managed 604); only
the same two lyrics files differ. Run it with `PAPERSIZE=letter` on a US Mac: files
that store no page size start from the default style, whose page size follows the
region (Letter in the US, A4 elsewhere) in both Aria and desktop, and the command-line
tool has no region of its own.

MuseScore 5 files (5.00) open with "open anyway", as desktop 4.7.5 does, and come
back identical to what 4.7.5 itself writes after forcing them open.

## Page layout

`layout_compare.py` checks that Aria draws the same pages as desktop: it compares page
counts and page 1 pixel by pixel against 4.7.5's PDF export (build `score_render_probe`;
needs poppler, Pillow and numpy).

```bash
PAPERSIZE=letter python3 sandbox/engraving/compat/layout_compare.py --out /tmp/aria-layout
```

September 2026 baseline: all 842 vtest scores have the same page count and a
pixel-identical page 1 (the 5.0 development engine: 533). Getting there needed the
desktop-equivalent master score setup after loading (see ENGINE.md).

Native tests in `tests/score_render_accidental_tests.cpp` cover the edit side, which
this check does not (build with `-DSCORE_RENDER_BUILD_TESTS=ON`):
`part names survive save and follow instrument replacement`,
`new dynamics and text reach linked parts`,
`blank part dynamics require approval`, and
`jumps and markers reach linked parts`.

## Live drawing matches the saved score

An edit can change the score without the engine redrawing it, so the page shows something
other than what was saved until the score is reopened (this happened with dragging a slur's
end). The edit sweep can write page 1 as drawn live and as drawn after reopening the saved
copy, for every edit and its undo:

```bash
ARIA_STALE_RENDER_DIR=/tmp/aria-stale build-aria-475-host/score_render_edit_sweep_tests
python3 sandbox/engraving/compat/compare_stale_renders.py /tmp/aria-stale
```

October 2026 baseline: 376 of 380 identical. The four that differ (`time-signature-*` and
`create-pickup-*`, full and part) come from the sweep's hand-written fixture, which writes
its clef after the time signature; the same edits on normally ordered scores draw identically.


## Random-edit stress test

`compat/fuzz_edits.py` runs `score_render_fuzz` (tests/score_render_fuzz.cpp): seeded random
edits on many scores, checking for crashes, corruption, failed saves or reopens, stale layout
(live vs reopened `layoutFingerprint`), round-trip and undo differences, then desktop 4.7.5 on
the final files. A score that grows past `--max-memory` (4096 MB) is stopped and reported as a
`memory` failure, so a runaway edit cannot fill the disk through swap. Every failure prints a REPRO command. For crashes, build the AddressSanitizer
variant and replay with `ARIA_FUZZ_PARANOID=1` (full relayout after every edit, so a crash shows
up right after the edit that caused it); `ARIA_FUZZ_TRACE_CORRUPTION=1` names the first edit
that damages a bar.

```bash
cmake -S sandbox/engraving -B build-aria-475-asan -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo -DSCORE_RENDER_BUILD_TESTS=ON \
  -DQt6_DIR=$HOME/Qt/6.11.0/macos/lib/cmake/Qt6 -DSCORE_RENDER_QT_HOST_ROOT=$HOME/Qt/6.11.0/macos \
  "-DCMAKE_CXX_FLAGS=-fsanitize=address -fno-omit-frame-pointer" "-DCMAKE_EXE_LINKER_FLAGS=-fsanitize=address" \
  "-DCMAKE_SHARED_LINKER_FLAGS=-fsanitize=address"
python3 sandbox/engraving/compat/fuzz_edits.py --scores 40 --steps 150 --seed 1
```

Goldberg paste finding (October 2026, fixed November 2026): the replay
`score_render_fuzz --score "demos/Demos Pre IOS Export/goldberg.mscz" --seed 1039 --steps 150 --check-every 25`
in the ASan build crashed on close by freeing something twice. First a tuplet (fixed in
`Score::endCmd`, BUG-040), then a grace note's articulation removed twice by one range delete at
step 102 (fixed in `deleteRangeAtTrack`, BUG-042); both are in `ENGINE.md`. The replay now closes
cleanly. Its checkpoints still report stale-drawing and round-trip differences after the step 100
paste, unchanged by these fixes.
