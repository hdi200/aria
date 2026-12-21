# Android source releases

The public source includes the Android application, Swift shims, Kotlin integration,
C++ bridge/audio code, shared iOS sources, MuseScore-derived engine, build scripts,
pinned SwiftPM dependencies and the modified vendored packages with their licenses.
Source snapshots exclude the same local/marketing material as iOS; see README.md.

## Release snapshots

| Source tag | Android build | Shared application baseline | Upload AAB SHA-256 |
| --- | --- | --- | --- |
| `android-1.0.0-5` | 1.0.0 (5), observed live before this publication | `3dc65eac5e` | `5964dec98cd5dc10c2cffb41aec1821558b3079023ab5774ae34f9473e83f04f` |
| `android-1.0.0-6` | 1.0.0 (6), submitted for review October 22, 2026 | `a18b3509ec` | `05f1a263ed1c053adca8b41c9436561d818b669328312ad6f298095984d63cdd` |
| `android-1.0.0-7` | 1.0.0 (7), released October 27, 2026 | `db4280a61c` | `c4ac2a9e2a575038e721bf85f2c43c4946ffa4ca1194b428396b7fd49cdda445` |
| `android-1.0.0-8` | 1.0.0 (8), prepared October 27, 2026 | `274214cb22` | `ecc42128dab20dc2d4c2afb7928fc296961c2a6b71e05638dbb658628b271813` |
| `android-1.0.0-9` | 1.0.0 (9), prepared October 28, 2026 | `31244cff5a` | `d59463a2bd616aa362bdea25de46a2c559a447bb88121c3969e25bb3750291eb` |
| `android-1.0.0-10` | 1.0.0 (10), prepared October 28, 2026 (version code 9 was already used on Play) | `b433a28294` | `6a8b0e6e8586ce9f1b004e47fe1fb6cdd664cd718920e967facbb0d354085d65` |
| `android-1.0.0-11` | 1.0.0 (11), prepared October 28, 2026 | `a4328d278e` | `dd4d1c80108d9e49e789593733de074370afc692e596fafd268f6a92701bef07` |
| `android-1.0.0-12` | 1.0.0 (12), prepared October 28, 2026 | `4917b13000` | `f5d5f92c765c05fe6d7cf397cce0b4ac70cd3cb4d2b88503e940a566654894b6` |
| `android-1.0.0-13` | 1.0.0 (13), prepared November 2, 2026 | `5a986722f1` | `22bcb7feab1eb0ca3f00d296f6e2686259fe46ef4e5d8efc1e32697326c9f46d` |
| `android-1.1.0-14`, `android-1.1.1-16`, `android-1.2.1-21`, `android-1.2.3-23` | 1.1.0 (14), 1.1.1 (16), 1.2.1 (21) and 1.2.3 (23), November 2026 | each tagged at the commit that set its version | not recorded |
| `android-1.3.0-24` | 1.3.0 (24), historical local candidate; hash does not identify the owner-uploaded artifact | `ac2e319b638e65f21f30c0fba6c98d254801d821` | `1804490fcd7e1006a8d81a67990a634e0ffb97f2df6e87ff14e4336e5c5aad1b` |
| `android-1.3.0-25` | 1.3.0 (25), prepared locally with document camera and editing crash fixes | `b69112e6935a97a8c8ad97a0e2d892396476bdf7` plus the changes committed next in `48cf412a27` (tagged there) | `6ce7bdda7552a2148f007f4ae96927bee00ce925c60559f6367a1f77c853cc7e` |
| `android-1.4.0-28` | 1.4.0 (28), built November 19, 2026; metadata draft only, no binary upload | `48cf412a27b1014cd403905a812118cb6d0ae468` | `3185f1fb64c03eeb294a9eed78718facedd00b58f57bd2eca9e83328719838b2` |
| `android-1.4.1-29` | 1.4.1 (29), built November 21, 2026; uploaded by the owner to the Play library, production draft 23 | `50de6dc863be8145a62b0b513f2e6096a2f8fb1c` | `99b21ed3f264629c49c6a9ca160328861f0c49737e6440021aba00f324cf0055` |
| `android-1.4.2-30`, `android-1.5.0-31`, `android-1.5.0-32`, `android-1.5.1-33` | 1.4.2 (30), 1.5.0 (31), 1.5.0 (32) and 1.5.1 (33), November 2026 | each tagged at the commit that set its version | not recorded |
| `android-1.5.2-34` | 1.5.2 (34), built November 28, 2026: faster Android note entry; ScannerCore 0.1.28; launch-tested on a Galaxy A35; live on Play November 28, 2026 (100%) | `f0f84918efbc0d7b7b4e8f036134c6544e3718f6` | `5c3346b6bd917ce47bb3e48021b0341934665efa22c5823822f91af13711c32e` |
| `android-1.5.3-35` | 1.5.3 (35), built November 28, 2026: 1.5.2 plus drum shortcut keys and the iPad library header fix; ScannerCore 0.1.28; live on Play November 28, 2026 | `55427743c8da20de5c484b526f747152ec01d7dd` | `041d8435fdc12c75ce8aa3a745a2f485ba5ff1e04ebdddee3af2600e68e160a4` |
| `android-1.5.4-36` | 1.5.4 (36), built November 29, 2026: 1.5.3 with ScannerCore 0.1.30; not run on a device | `a6603946fc14218e0ff9214bf64133ff59276e57` | `860ac14f4793e0eef5555cafdc78e3934f84e65b6eeaad574c54a82a1913fe3d` |
| `android-1.6.0-37` | 1.6.0 (37), built December 8, 2026: Aria in 12 languages, MuseScore 4.7.8 engine, part playback, swing, tap-to-hear, lyric verses, Fine, brass band instruments, last-measure crackle fix, playback on a normal audio stream (BUG-055), one paywall line for scanning, editing and playback; ScannerCore 0.1.30; the build from `a4d463a599` was launch-tested on the Medium_Tablet emulator, this rebuild only changes paywall text | `8be79e1ffc` | `a428a7a5c61d2213767ed784be907b4db2d786d6ea82b0f0cd21560151280afd` |
| `android-1.6.0-38` | 1.6.0 (38), built December 9, 2026: 1.6.0 (37) without the redundant bar menu beside the Repeats tools; ScannerCore 0.1.30; not run on a device or emulator | `2fba69e1c9` | `52e0c14613f44757ebfe50d232c357c438188792eae85c0b248bfc8c4f582c31` |
| `android-1.6.1-39` | 1.6.1 (39), built December 9, 2026: 1.6.0 (38) plus the Android edit speed and crash fixes from `bug-052-tail-crackle` (507f8b6df3); ScannerCore 0.1.31; launch-tested on the Medium_Tablet emulator (opens, creates and draws a score) | `e89b748108` | `b9c477414777f549e0920da822fc00b27271e47581cee4989956c88247ec3e80` |
| `android-1.6.2-40` | 1.6.2 (40), built December 10, 2026: 1.6.1 (39) with toolbar and panel shadows drawn at their opacity instead of solid black (BUG-058, c8c97f54e4); ScannerCore 0.1.31; release bundle launch-tested on the Medium_Tablet emulator (opens a score, edit mode, no crash) | `621a362ef1` | `0e70eb9c2c237a64481a1d80dabce97b7d5ff4591ba149d3dd7675548a935957` |
| `android-1.6.3-41` | 1.6.3 (41), built December 11, 2026: 1.6.2 (40) plus bundled files prepared off the main thread at launch (BUG-056 ANR, 9f95a14ab8) and Recently Opened kept in one order (c59ff200c6); ScannerCore 0.1.31; sideload APK of the same source checked on a cloud OPPO A38 (fresh and warm launch, New Score) | `95fc8c0d11` | `d4069d7fdc90a1e1197efca9db24e4711e5b6dd05e1a1c88ff68838952fb0155` |
| `android-1.6.4-43` | 1.6.4 (43), built December 16, 2026: faster editing on Android (Kotlin Edit panel, tool bar and instrument picker on phones and tablets, fewer screen rebuilds, Mixer fader redraws), the Lyrics tap fix under a strip's "more" arrow, whole-bar drum staff selection shows the drum pad, MuseScore engine crash guards (BUG-059, BUG-060, BUG-061), and the "Editing should feel faster now!" message in 12 languages; ScannerCore 0.1.31; 1.6.4 (42) had the same code with "phones" in that message and was never uploaded; 42 was launch-tested on the Galaxy_S25 emulator, 43 was not; sent for review December 16, 2026 | `75dd095306` | `eeff376fbe527557cddde4465abf84aa531d60f2ef33fc6ade74199e59262d1c` |
| `android-1.6.4-44` | 1.6.4 (44), built December 16, 2026: 1.6.4 (43) plus the tablet Edit panel kept above Android's navigation buttons (BUG-063); same engine as 43 (all 133 engine symbols present); ScannerCore 0.1.31; the fix was checked on the Medium_Tablet emulator in a debug build, the release build was not launch-tested; sent for review December 16, 2026 (full rollout) | `6db0008d08` | `e0d0404bec3801987cc09f5a911f1bf4c9a10d40a87f0de26e9ca2fefea2458a` |
| `android-1.7.0-45` | 1.7.0 (45), built December 18, 2026: 1.6.4 (44) plus experimental dark mode, TalkBack speaking the selection and score pages, Contact Support in Settings, and every staff shown on big orchestral pages (BUG-064); engine rebuilt (all 133 engine symbols present); ScannerCore 0.1.31; a release APK of the same source was launch-tested on the Galaxy_S25 emulator (opens a score, Edit mode, no crash); submitted to Play December 18, 2026 (full rollout) | `b0c046215b` | `05a5aca9748969d114f5b6454ecf7ccb7b2e507e4a740838431c66915889e27a` |
| `android-1.7.1-46` | 1.7.1 (46), built December 18, 2026: 1.7.0 (45) plus the tablet top bar fix (BUG-070) and the full license texts; engine unchanged (same build ID, all 133 engine symbols present), and the store bundle opened a score, Edit mode and Parts on the tablet emulator and two rented Samsung tablets; ScannerCore 0.1.31; live on Play December 18, 2026 (full rollout) | `5cd8604c82` | `4eaed07faa019ef53c2eeb4b1793d06cd92b5e1f08a6eb381c9b07b8b8dabad3` |
| `android-1.7.2-47` | 1.7.2 (47), built December 19, 2026: 1.7.1 (46) plus entering notes with TalkBack (IOS-075) and the piano spelling fix (BUG-072); engine rebuilt (all 133 engine symbols present); ScannerCore 0.1.31; the store bundle opened a score and entered a note on the Galaxy_S25 emulator; uploaded to Play December 19, 2026 (full rollout) | `8683e6bd6d` | `55e63310b7c5cc72728c68e4a13d3f9a4aa55b4a5f5c06f44e848170abb61057` |
| `android-1.7.3-48` | 1.7.3 (48), built December 19, 2026: 1.7.2 (47) plus the top bar fix (BUG-074); same engine as 47 (same build ID); ScannerCore 0.1.31; the store bundle passed every top bar menu and part on the tablet emulator and two rented Samsung tablets | `PENDING` | `fc91bf74fe5fe917762793a30f06f47e950afc12aea625d86182ae7c71bbe4de` |
| `android-1.8.0-50` | 1.8.0 (50), built December 21, 2026: 1.7.3 (48) plus the silent note fix (BUG-076), the scan sheet fix (BUG-075), dark mode following the system by default, Score Paper (White by default), setlist keys (IOS-078), loops across pages (IOS-079), the tablet voice button (IOS-077), the … button fix (BUG-081), scores with "&" in the name (BUG-082), hidden controls kept across setlist tunes (BUG-083), a tap in Note Entry selecting instead of placing a note, and What's New 9 (without the old languages page); engine rebuilt for the setlist-key MusicXML export; ScannerCore 0.1.32 (drum-only pages; tag pushed December 21); a sideload APK of the same source opened a score, entered Note Entry and selected a bar by tapping on the Galaxy_S25 emulator | `3e879727ff` | `dce29f2010cd19cf0a881e7a7a49d22068a036222c2fc36038feaa1e394af92b` |

November 21 handoff: 1.4.1 (29) carries the MuseScore 4.7.7 engine and ScannerCore 0.1.26
(`28b7315be0b4b0ca6a21356b2edd2a01dab28c3d`). 1.4.0 (28) was live in production by then.
Draft 23 has the release name and notes; the bundle is in the library and still needs
attaching to the draft. Not run on an emulator or device.

November 19 handoff: the new local 1.4.0 (28) bundle uses public ScannerCore 0.1.23,
revision `d14c2a2dbbda5c1e4aad98c1ba20dc51be5b5ce0`. Signed bundle/model/native checks
pass. Production draft 22 has the new name and notes, but no binary attached. The
owner authorized local commits/builds and metadata drafts only; no push, upload or
submission was performed. The pending source tag is not a published tag.

November 18 handoff: production 24 was independently observed live. The owner then
handled Play and asked us to stop Chrome; build-25 submission/rollout was not
independently rechecked. The final local build-25 hash is recorded above, not a
claim that this artifact was uploaded. ScannerCore 0.1.19 is publicly available at
revision `bdfb8cda1e604525ee139a9423ed2edc81390ecd`. Pending Aria tags above have
not been published; a baseline alone omits the local release changes. Exact source
patches and artifact provenance are retained in the local scanning release record.

Historical builds 5 and 6 use the same Android production implementation and pinned dependencies;
version 6 adds the shared instrument-catalog and library-confirmation fixes and
increments the Android build number. Version 7 adds crash fixes in the shared engine
(FluidSynth locking, cloned-score file info), the vendored skip-ui padding patch and the
Android saved-state trim. Version 8 adds the bridged-state restore fix (skip-ui), partial-bar
transpose and pitch-nudge fixes, and Android key signature and scrolling fixes. Documentation/source packaging was added
when publishing these snapshots. The old private repository's audit history and
local notes are not imported into public Git history.

For a release checkout:

```sh
git clone https://github.com/hdi200/aria.git
cd aria
git checkout android-1.0.0-6
git lfs pull
```

Use [the Android build recipe](README.md). The root repository also includes the
shared GPL-covered engine and iOS sources referenced by Android symlinks. Git LFS
is required to retrieve the actual shared SoundFont, rather than its text pointer.

## Reproduction limits

The snapshots provide modifiable application and integration source and a documented
build recipe. They do not include signing keys, installed SDK/compiler binaries,
store metadata, private benchmark results, optional promotional media, or compiled
APKs/AABs. A separately signed rebuild is not claimed to be byte-identical to the
publisher-signed Play artifact. Exact external dependency versions/licenses remain
relevant when rebuilding or redistributing them; see THIRD_PARTY_NOTICES.md.

The in-app Open Source screen already links to this public repository. This source
publication makes the Android integration available at that location; it does not
change an app binary or trigger a Play rollout. For future Android releases, update
the versioned source snapshot together with the release record.
