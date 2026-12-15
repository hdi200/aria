# Crashes in MuseScore's own code

Bugs found while testing Aria that are in MuseScore's engine, not in Aria's code, and whether
MuseScore's GitHub has a report. Searched December 14, 2026 (issues and pull requests, open and
closed, by keyword). "None found" means the search didn't turn one up, not that none exists.

"Seen in desktop" means reproduced in the official MuseScore Studio 4.7.8. The rest were found in
Aria's build of the 4.7.8 engine, in code Aria didn't write; they need a desktop check before
being reported. Details of each guard are in `ENGINE.md`.

## Guarded in Aria

| # | What happens | Seen in desktop | MuseScore report |
|---|---|---|---|
| 1 | Select All, Delete, close: crash when a guitar bend starts on a note in parentheses (brackets freed twice) | Yes, crash | Reported December 14, 2026: #36077. Related, closed: #33968 (remove parentheses, crash on quit), #34481 (guitar bend hold, crash on close) |
| 2 | Change the time signature and undo: extra copies of guitar bends stay behind; the next edit can crash | Yes, the extra bends are saved in the file; no crash seen | Reported December 14, 2026: #36078 |
| 3 | Slur left on a chord that was removed, then crash in layout | No | Related, open: #34742, with open fix PR #35958 (spanners with invalid start or end) |
| 4 | Deleting a range with a grace note that has an articulation: crash on close | No | Possibly #33159 (closed; delete a selection including grace notes, crash on close) |
| 5 | Entering a note over a tuplet's only chord: crash on close | No | None found |
| 6 | Time signature change splits a tuplet's last note; the next one never finishes and uses up memory | No | Similar freeze: #35474 (closed), but for stave sharing in 5.0 |
| 7 | Tuplet over a note with several attached lines (guitar bends): reads past a list | No | None found |
| 8 | Deleting bars crossed by a line on a staff linked to tablature: crash on close | No | None found |
| 9 | Time signature change with a tie into the bar, in a score with parts: crash on close | No | None found |
| 10 | Changing voice leaves every second articulation behind | No | Possibly #23923 (closed; articulation disappears when the voice changes) |
| 11 | Selected items that were removed are read after layout (Google Play crash) | No | None found |
| 12 | Stale first bar of a multi-bar rest (Google Play crash, never reproduced) | No | Nearby, open: #35399 (crash moving through a multi-bar rest) |
| 13 | Drawing staff lines for a bar with no system (Google Play crash, never reproduced) | No | None found |

## Still open in Aria (backlog BUG-060)

| What happens | MuseScore report |
|---|---|
| Key signature change, crash in `ChordLayout::fillShape` (`arpeggio-3` seed 29006) | None found |
| Two-note tremolo chords freed twice when a part is first built | None found; may depend on how Aria builds parts |
| Note freed during a time signature change (`Dynamic_Strings` seed 1) | Nearby, open: #33818 (time signature change in a score with parts) |
| Tie freed twice after adding a note to a tied chord; tie jump list reading a freed note | None found |
| Hairpin's link to a freed item (`Dynamic_Strings` seed 3) | Nearby: #35641 (closed; hairpin in a score with parts, crash on close) |
| `makeGap` using a missing rest inside a tuplet | None found |
