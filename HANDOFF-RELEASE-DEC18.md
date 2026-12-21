# Handoff: next iOS and Android release (December 18–21, 2026)

**Update, December 21, 2026: 7.11.0 / 1.8.0, both in review.** iOS 7.11.0 (33) is waiting for App Review
(automatic release to everyone after approval); build 33 answered "no non-exempt encryption", as 30–32 did.
Android 1.8.0 (50) is sent to Google for review as a full production rollout; managed publishing is off, so it
publishes when approved. 7.10.2 (32) is live. Android 1.7.3 (48) never went to production: 1.8.0 replaces 1.7.2 (47).
Both builds are from `3e879727ff`: dark mode following the device (Auto by default), Score Paper, setlist keys
(IOS-078), loops across pages (IOS-079), the tablet voice button (IOS-077), BUG-075, BUG-076, BUG-077 (ScannerCore
0.1.32), BUG-081, BUG-082, BUG-083, BUG-084 (Android: a tap in Note Entry selects) and What's New 9. Store notes in
12 languages end with "Thanks for using Aria!". Records: `promo/release-7.11.0-33/`, `promo/release-android-1.8.0-50/`.
Not yet done: loops across pages on a real device, the unit tests, and the `ios-7.11.0-33`, `android-1.7.3-48` and
`android-1.8.0-50` source tags. App Store Connect also asks for updated age rating answers (by January 15, 2027) and
China's security assessment and AIGC declaration (by January 31, 2027).

**Update, December 19, 2:12 AM: 7.10.2 / 1.7.2.** Version bump 8683e6bd6d: entering notes with VoiceOver and TalkBack
(IOS-075) and the piano spelling fix (BUG-072). iOS 7.10.1 (31) was taken out of review and replaced by 7.10.2 (32), now
waiting for App Review (automatic release after approval). Android 1.7.2 (47) is uploaded to Google Play (full rollout);
the owner sends it for review. Store notes can't contain ♯: App Store Connect refuses it. Record: `promo/release-7.10.2-32/`.

**Update, December 18, 11:07 PM: 7.10.1 / 1.7.1.** Version bump 5cd8604c82: the tablet top bar fix (BUG-070) and the
full license texts. Android 1.7.1 (46) is live on Google Play (full rollout). iOS 7.10.0 (30) is live, and iOS 7.10.1
(31) is submitted and waiting for App Review (automatic release after approval). Record: `promo/release-7.10.1-31/`.

**December 18, 3 AM: both submitted.** iOS 7.10.0 (30) is waiting for App Review (automatic release
after approval). Android 1.7.0 (45) is submitted to Google Play (full rollout, goes live after review).
Record: `promo/release-7.10.0-30/README.md`. Version bump: b0c046215b. The commits and the Android tag were pushed December 18, 2026.

Store notes are the previous ones plus an accessibility line and a full-scores line (the owner's choice).

## Live before this release

- iOS 7.9.2 (28). 7.9.3 (29) was uploaded December 16 but never submitted, so 7.10.0 replaces it and is the
  first iOS version with the engine crash guards (BUG-059, BUG-060, BUG-061).
- Android 1.6.4 (44), live.

## What the next release adds (commits after 4638ab2503)

| Change | Commit | Platforms | Docs |
| --- | --- | --- | --- |
| VoiceOver speaks the selection, labels the score pages, announces results | 8f66e0facb | iOS | TO_TEST.md |
| Contact Support row in Settings (mail to support@ariascore.com) | 256652b2c8 | Both | TO_TEST.md, IOS_CHANGES 186 |
| Experimental dark mode (Settings → Appearance) | 262c82f7ef | Both | IOS-072, IOS_CHANGES 184 |
| TalkBack speaks the selection and score pages | 262c82f7ef | Android | IOS_CHANGES 183 |
| Big orchestral scores: staves past the bottom of the page are shown | 898680d215 | Both | BUG-064, IOS_CHANGES 185 |
| Android build fixes for the dark mode / TalkBack commit | 898680d215 | Android | IOS_CHANGES 184 |
| Video export Share works on iPadOS 17 (user report) | committed with this handoff | iOS | BUG-065, IOS_CHANGES 187 |

## How each was checked

- **BUG-064:** iPad Pro 13 and iPhone 17 Pro simulators, Android Medium_Tablet emulator (debug build, engine
  rebuilt): every staff shows in view and edit mode, edit mode scrolls to the bottom staff, taps and note entry
  land there. The saved file stays A4, format 4.70. Run before the release: native tests 9/10 (the known
  `Dynamic_Strings` stale check) and round trip 890/892 (`lyrics-15`/`lyrics-16`), both as before. Exports not checked by eye.
- **Dark mode / TalkBack:** iOS checked earlier; the Android debug build now builds and runs (light mode looked
  normal). Dark mode and TalkBack themselves not checked on Android.
- **BUG-065:** not reproduced (no iPadOS 17 simulator); iOS typecheck passes.
- **Contact Support, VoiceOver:** see TO_TEST.md.

Test scores for BUG-064: MuseScore's Symphony Orchestra template
(`share/templates/08-Orchestral/02-Symphony_Orchestra`, 25 parts) with `<spatium>` in `score_style.mss` raised
from 0.95 to 1.75, and the Concert Band template (`07-Band_and_Percussion/01-Concert_Band`, 31 parts) as is.
Zip the template folder into an `.mscz`.

## Steps to release (as for 7.9.3 / 1.6.4)

1. Versions: this is a feature release, so a minor bump is suggested, iOS 7.10.0 (30) and Android 1.7.0 (45),
   unless the owner prefers otherwise. iOS: `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` in
   `MuseReaderiOS/Aria.xcodeproj/project.pbxproj` (Aria target). Android: `MuseReaderAndroid/Aria/Skip.env`.
2. Store notes in 12 languages, in `promo/release-<ios ver>-<build>/ios/app-store-whats-new*.txt` and the Android
   folder; ask the owner whether to write new notes or reuse the last ones. The in-app What's New
   (`UpdateNoticeStore`, "the usual") only if the owner asks.
3. iOS: archive and upload as in `promo/release-7.9.3-29/README.md` (local ScoreScanner override for the
   onnxruntime certificate problem; `xcodebuild -exportArchive` with `ExportOptions-upload.plist`).
4. Android: the engine **must** be rebuilt (`scripts/build-render-core.sh`, then `scripts/build-engine.sh`; the
   local `libaria_engine.so` from December 18 already has BUG-064), bundle with the arm64 wrapper, check the
   `msr` symbols, launch-test the release build once (native code changed), record the SHA-256, add a
   SOURCE_RELEASES row and tag after the owner OKs the push. See `MuseReaderAndroid/AGENTS.md`.
5. Leave "Submit for Review" (App Store) and the Play rollout to the owner unless told otherwise.

## Open issues found on December 18 (not release blockers)

- **BUG-066:** Undo after changing the staff size in Page Settings undid the note before it; the sheet then
  showed the new size while the page showed the old one. Not investigated.
- iPhone edit mode: after a fast scroll on a tall page, a strip at the top stayed half-drawn until the next
  scroll. Not checked whether normal scores do the same.
- Android tablet view mode: the page slider covers the last staff of a tall page while the controls show
  (the same overlap as on any page; hiding the controls shows it).
- A page whose first system doesn't fit under the title shows only the title (desktop does the same). A
  "Fit to page" staff-size suggestion was discussed with the owner, not started.
