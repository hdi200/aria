# iOS source releases

Each App Store version of Aria has a tag in this repository, so anyone can get the source for the version they have.
Versions and dates are from the App Store's version history. Older than 3.5 is not listed there.

"Recorded" means the release notes name the commit the build was made from. "Version commit" is the commit that set
that version and build number. "Closest saved source" is the last commit before the release, for versions whose build
commit was not written down.

| Tag | Version (build) | Live | Commit | How it was matched |
| --- | --- | --- | --- | --- |
| `ios-3.5` | 3.5 | 2026-08-12 | `5f63ff2a02` | closest saved source |
| `ios-4.1` | 4.1 | 2026-08-29 | `9b478664ca` | closest saved source |
| `ios-4.3` | 4.3 | 2026-08-30 | `9b478664ca` | closest saved source |
| `ios-4.5` | 4.5 | 2026-08-31 | `f7cbe5ca24` | closest saved source |
| `ios-4.7` | 4.7 | 2026-09-08 | `7704d0df62` | closest saved source |
| `ios-5.0` | 5.0 | 2026-09-15 | `f2a78143b8` | closest saved source |
| `ios-5.1` | 5.1 | 2026-09-17 | `a5bbb1378c` | closest saved source |
| `ios-5.3` | 5.3 | 2026-09-20 | `a96f32589f` | closest saved source |
| `ios-5.5` | 5.5 | 2026-09-24 | `b196aed278` | closest saved source |
| `ios-7.0` | 7.0 | 2026-10-13 | `206bbf9674` | closest saved source |
| `ios-7.2-7` | 7.2 (7) | 2026-10-28 | `a4328d278e` | version commit |
| `ios-7.2.1-8` | 7.2.1 (8) | 2026-10-29 | `4917b13000` | version commit |
| `ios-7.3-9` | 7.3 (9) | 2026-11-05 | `a9d9c83792` | version commit |
| `ios-7.3.1` | 7.3.1 | 2026-11-06 | `a9d9c83792` | closest saved source |
| `ios-7.4` | 7.4 | 2026-11-11 | `18cb90e5b5` | closest saved source |
| `ios-7.5` | 7.5 | 2026-11-12 | `67f9840879` | closest saved source |
| `ios-7.6.0-16` | 7.6.0 (16) | 2026-11-18 | `ac2e319b63` | closest saved source |
| `ios-7.7.0-17` | 7.7.0 (17) | 2026-11-20 | `48cf412a27` | version commit |
| `ios-7.7.1-18` | 7.7.1 (18) | 2026-11-21 | `50de6dc863` | recorded |
| `ios-7.7.2-19` | 7.7.2 (19) | 2026-11-26 | `3758bd5c66` | version commit |
| `ios-7.8.1-21` | 7.8.1 (21) | 2026-11-27 | `d61494be7f` | version commit |
| `ios-7.8.2-24` | 7.8.2 (24) | 2026-11-29 | `a6603946fc` | recorded |
| `ios-7.9.0-26` | 7.9.0 (26) | 2026-12-09 | `2fba69e1c9` | recorded |
| `ios-7.9.1-27` | 7.9.1 (27) | 2026-12-10 | `e89b748108` | recorded |
| `ios-7.9.2-28` | 7.9.2 (28) | 2026-12-12 | `95fc8c0d11` | recorded |
| `ios-7.10.0-30` | 7.10.0 (30) | Live December 18, 2026 | `b0c046215b` | recorded |
| `ios-7.10.1-31` | 7.10.1 (31) | Never shipped: taken out of review December 19, 2026, replaced by 7.10.2 | `5cd8604c82` | recorded |
| `ios-7.10.2-32` | 7.10.2 (32) | Live by December 21, 2026 | `8683e6bd6d` | recorded |
| `ios-7.11.0-33` | 7.11.0 (33) | In review December 21, 2026 | `3e879727ff` | recorded |

## For every release

1. Build from a commit, not from uncommitted changes.
2. Tag it `ios-<version>-<build>` (and `android-<version>-<code>`), then add a row here or in
   `MuseReaderAndroid/SOURCE_RELEASES.md`.
3. Push the commit and the tags before the version goes live.
4. Build with open-source Qt only. `Views/OpenSourceLegalView.swift` and `Resources/Legal` must name the Qt and
   ScannerCore versions in the build.
