# Open Source Release Compliance

Use this checklist for every public build of Aria.

## Source Release

- Publish the full corresponding source for the shipped binary.
- Include the exact `MuseReaderiOS` source, `sandbox/engraving`, bridge code, Xcode project, build scripts, and the MuseScore source snapshot used by the render-core build.
- For Android, also include `MuseReaderAndroid` application/integration sources, framework shims, native bridge/audio sources, Gradle/SwiftPM build inputs, dependency pins, and modified vendored packages with their licenses. See `MuseReaderAndroid/README.md` and `SOURCE_RELEASES.md` in that directory.
- Include build instructions with required Xcode, CMake, Ninja, Qt for iOS, and host Qt versions.
- Tag the source release with the same version/build number used for the public build.
- Record Android source snapshots by version code; the iOS and Android app version numbers are independent.
- Keep the GPLv3 license text and third-party notices in the release archive.

## App Bundle Notices

- Keep `Resources/Legal/GPL-3.0.txt` in the app bundle.
- Keep `Resources/Legal/THIRD_PARTY_NOTICES.md` in the app bundle.
- Keep dependency license files in `Resources/Legal`.
- Provide an in-app Open Source & Licenses screen that explains the GPLv3 status, no-warranty notice, and source availability.

## Release Hygiene

- Do not include `DerivedData`, `.DS_Store`, `xcuserdata`, or local build outputs in source releases.
- Do not move `sandbox/engraving` immediately before release; document it as the render-core source location instead.
- Verify create, edit, save, reopen, import, export, playback, and legal screen access on a device before tagging.

## December 18, 2026: licenses screen and source tags

- The Open Source Licenses screen says Aria is GPLv3, shows the copyright and no-warranty notices, and opens every
  bundled license text. `scripts/update-legal-notices.py` rebuilds the collected files.
- Added notices for Qt's version, license and source, the code inside Qt, the engine's small libraries and fonts, Skip and
  the Android libraries.
- Every App Store version since 3.5 and the Android versions since 1.0.0 have source tags. See
  `MuseReaderiOS/SOURCE_RELEASES.md` and `MuseReaderAndroid/SOURCE_RELEASES.md`; the steps for new releases are there.
- The iOS app builds with the open-source Qt 6.11.0 packages, like Android with 6.11.1.

## Prepared update — November 21, 2026

- Versions: iOS **7.7.1 (18)** and Android **1.4.1 (29)**, from source `50de6dc863` (MuseScore 4.7.7 engine,
  ScannerCore **0.1.26**, `28b7315be0b4b0ca6a21356b2edd2a01dab28c3d`). 7.7.0 (17) and 1.4.0 (28) were live by then.
- ONNX Runtime 1.27.0: Microsoft's `download.onnxruntime.ai` stopped serving the pinned pod archive on November 21
  (wrong certificate, then 404). The iOS build used a public GitHub copy whose SHA-256 equals the pin
  (`8c74edd600eafc3055de9e8f7a9602afee44ed516913cb5e132bca02cc34622c`), placed in SwiftPM's cache under the original
  URL; SwiftPM verified the checksum again. Its contents match the copy SwiftPM verified on November 16. No source change.
- [x] Scanner smoke check with that archive: ScannerCheck reads two Real Book pages identically to the previous build
  (notes, bars, 20 chord symbols, title and composer).
- [x] iOS archive 0 errors / 88 warnings; IPA zip, deep strict signature, 7.7.1 (18) app and share extension,
  iPhone/iPad, framework minimum OS 17 and the five model hashes pass. Engine revision `b750c43` (4.7.7) present.
- [x] Android AAB passes `inspect-play-bundle.py`; version 1.4.1 (29); engine 4.7.7; notice 0.1.26.
- [ ] Device legal-screen and scanning/editing smoke checks on these binaries.
- [ ] Aria source pushed before distribution (`50de6dc863` is local only at the time of writing).

## December 16, 2026: Aria history cleanup

Aria's own commits were rewritten to remove local folder paths and a tester's device details from old notes, and to
use a private author email. Every `android-*` tag kept the same source under a new commit ID; only those notes lines
changed. MuseScore's own history and tags (`v4.7.x`, upstream main) are unchanged. Commit IDs in these documents
were updated to the new ones.

## Prepared update — November 19, 2026 (released as 7.7.0 (17) and 1.4.0 (28))

- Versions: iOS **7.7.0 (17)** and Android **1.4.0 (28)**.
- November 20: ScoreScanner's history was rewritten to move its standalone app out; every tag kept the same
  ScannerCore source under a new commit ID (0.1.23 is now `d22855b`; `d14c2a2` no longer exists). Source now pins
  **0.1.24** (`c474e9659ab9bdda51775cb647e58cb441c69a43`) with notices and legal links to match. The 7.7.0 (17) and
  1.4.0 (28) binaries below were built with 0.1.23 and show 0.1.23 links; build again before shipping 0.1.24.
- Later on November 20: source pins **0.1.25** (`fcf29bc3de4508adbd42b6b6412cd5ff31d0c31b`; a voice staff stays with
  its piano on tight-cropped and curled photos), with notices and legal links to match. Build again before shipping.
- November 21: source pins **0.1.26** (`28b7315be0b4b0ca6a21356b2edd2a01dab28c3d`; curled phone photos straightened,
  chord names on guitar diagrams read, voice/piano systems found on edge-traced songbook photos, written note values
  follow bar-fit, slurs on dangling cue grace notes dropped so they no longer crash, `ScoreBar` bar positions), with
  notices and legal links to match. Build again before shipping.
- November 27: source pins **0.1.27** (`d0d92124294924101fb5744d08ef4bc3847d6fdd`; all parts of a bar share one time
  signature so MuseScore opens the file, crooked flat book scans straightened, a transposing part printed in C no
  longer takes its neighbours' key), with notices and legal links to match. Build again before shipping.
- November 27: source pins **0.1.28** (`005d529baf3504df5307daadf07561abba2e03df`; page percentiles found by counting
  instead of sorting, so a page reads 1.5-2x faster with byte-identical output on the full scanner regression), with
  notices and legal links to match. Build again before shipping.
- November 29: source pins **0.1.30** (`671123cb5f197aeefb1db6f906e868239244bbb6`; concert castanet parts on two-line
  staves are read, and every printed tempo mark becomes a metronome mark), with notices and legal links to match.
- December 9: source pins **0.1.31** (`80c3c50001fb64d1a02f934a8b3600854f5860ca`; the meter changes only where a time
  signature is printed, so an overfull bar is cut and marked "check bar" instead of getting a meter like 1024/4; bar
  repeat signs and multi-bar rests count as the bars they stand for; concert-pitch band scores are told from
  transposed ones), with notices and legal links to match. Build again before shipping.
- December 20: source pins **0.1.32** (`2f43f8ad050bd40c169573d349f0c96be6c97390`; drum-only pages are read, with the
  percussion clef, x noteheads and drum sounds), with notices and legal links to match. The tag has to be pushed before
  either app ships. Build again before shipping.
- [x] Both apps pin public ScannerCore **0.1.23**, revision `d14c2a2dbbda5c1e4aad98c1ba20dc51be5b5ce0`; anonymous tag resolution verified.
- [x] Normal remote package resolution succeeds for both platforms; no local scanner override.
- [x] ScannerCore unit tests: **167 tests in 19 suites pass**.
- [x] Bundled scanner notices and legal-screen source links point to 0.1.23.
- [x] New iOS archive/IPA and Android AAB built and structurally validated; model hashes and notices match 0.1.23.
- [x] iOS 7.7.0 (17) installed over existing iPhone/iPad apps, installed version queried and launch succeeded on both.
- [ ] Device legal-screen and full scanning/editing smoke checks on the new binaries; installation/launch is not that check.
- [ ] Matching Aria source tags published before distribution.

The owner authorized local commits, release builds, installation on their iPhone/iPad,
and store metadata drafts. **No pushes, binary/screenshot uploads, review submission
or publishing** are authorized in this preparation step. Earlier versioned evidence
below is historical and does not verify these new binaries.

## ScoreScanner / ScannerCore release

Keep the app and ScannerCore package together in the existing
[hdi200/ScoreScanner](https://github.com/hdi200/ScoreScanner) repository.

- [x] Original scanner code has a GPLv3 LICENSE and third-party notices.
- [x] Scanner rest fix and synthetic tests are committed and tagged 0.1.19 locally.
- [x] Aria pins 0.1.19, revision `bdfb8cda1e604525ee139a9423ed2edc81390ecd`.
- [x] Aria's legal screen and bundled notices link to that exact scanner source tag.
- [x] Push the prepared scanner source and 0.1.19 tag after owner approval.
- [x] Existing repository is public; anonymous tag check resolves 0.1.19 to `bdfb8cda1e604525ee139a9423ed2edc81390ecd`.
- [x] Resolve Aria's normal remote package without a local override.
- [x] Build local iOS 7.6.0 (16) and Android 1.3.0 (25) candidates; bundled notices/model checks pass.
- [x] Record scanning evidence: owner-reported iPhone smoke/first use; build-24 physical cloud Moto PDF open/save/reopen; final build-25 phone/tablet emulator checks.
- [ ] Verify legal screen access on the release device; bundle checks do not establish this UI check.
- [ ] Publish the matching Aria source tag for the app version/build being distributed.

Preserve Package.swift, ScannerCore and ONNX bridge sources, model files, tests,
model export/training scripts, dependency checksums, license texts and Vendor notices
at the exact source tag. Local scan data and private benchmark outputs stay excluded.
Do not ship until the remaining release gates above are complete.

November 18 handoff: the exported iOS 7.6.0 (16) IPA has the ONNX packaging correction
but does not contain the later native editing crash fixes rebuilt into Android 25.
Matching Aria source publication remains pending. Owner-handled Play state was not
rechecked after the instruction to stop Chrome. Local detailed evidence and remaining
checks are in `promo/scan-import/RELEASE_STATUS.md` at the repository root.

Reference: [GPLv3 sections 1 and 6](https://www.gnu.org/licenses/gpl-3.0.html).
