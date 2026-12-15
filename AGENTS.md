# Repository Agent Notes

New to the project? Read [ONBOARDING.md](ONBOARDING.md) first: how the engine, iOS app and Android app fit together, how to add a feature, how to check your work, and the owner's rules. The notes below are the hard rules that always apply.

## MuseReader iOS builds

- The active Xcode project and scheme are `MuseReaderiOS/Aria.xcodeproj` and `Aria`.
- The `Aria` target has an always-out-of-date render-artifacts shell phase. Running a full `xcodebuild` therefore enters CMake/Ninja even for Swift-only work.
- For Swift or SwiftUI-only changes, Codex must not invoke that Xcode build or the CMake render-core target merely as a routine verification step. Preserve and reuse the outputs in `/tmp/musescore-score-render-core-ios`; do not clean them.
- Rebuild `MuseScoreRenderCore` only when the user explicitly asks, when `sandbox/engraving`, its MuseScore/Qt dependencies, or native bridge/link requirements change, or when a required native artifact is missing.
- Prefer lightweight source checks for SwiftUI-only edits and let the user run the app from Xcode when device verification is needed.

## MuseScore file compatibility

- Aria-saved scores must open unchanged in the current stable desktop MuseScore Studio (4.7.8, file format 4.70) and in 4.7.6 and 4.7.7, which many users still have. MuseScore 5 is unreleased.
- The engine in `src/` is MuseScore 4.7.8 (tag `v4.7.8`) plus a few Aria patches, listed in `sandbox/engraving/compat/ENGINE.md`. It writes genuine 4.70 files; there is no version relabeling.
- Do not merge upstream `main` into `src/`; it is MuseScore 5 development and writes format 5.00. Move to a newer release tag only, using the steps in `ENGINE.md`.
- Files newer than 4.70 are opened anyway (like desktop's "Open anyway") and saved back as 4.70.
- After any engine or writer change, run the checks in `sandbox/engraving/compat/README.md` (host build in `build-aria-475-host`) once, right before the commit, and compare the reports with the previous run.
- Bugs in MuseScore's own code: guard against them in Aria, but never let Aria save a score that crashes desktop MuseScore. Log each one in `sandbox/engraving/compat/NATIVE_CRASHES.md`. Report them to MuseScore only when the owner asks.

## Priorities and time

- Bugs from real users and Play or App Store crash reports come first. Crashes that only random testing finds go in the backlog, unless they can damage a saved file.
- Use quick, targeted checks while working. Run the full desktop and random-edit checks once, right before a commit; run them again only if engine or writer code changes after that.
- If a side investigation starts to drag, stop and ask the owner before going on.
