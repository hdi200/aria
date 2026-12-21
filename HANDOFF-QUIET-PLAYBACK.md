# Handoff: quiet playback on Android tablets (BUG-055)

> **Out of date (checked December 21, 2026).** The fix is committed (`a4d463a599`, December 8), pushed and shipped
> in Android 1.6.4 and later. Only the device listening check is left: BUG-055 is "Needs device QA" in
> `MuseReaderiOS/FEATURE_REQUESTS_AND_BUGS.md`. The rental recipe below is still useful.

December 8, 2026. Branch `engine-4.7.8`, **uncommitted**. Don't touch the untracked
`HANDOFF-L10N-SHOTS/` folder; it belongs to other work.

## The report

A tester said playback sounds quiet on their Android tablet; iOS sounds fine. They sent a
video, which isn't in the repo. Logged as BUG-055 in `MuseReaderiOS/FEATURE_REQUESTS_AND_BUGS.md`.

## What was found (cloud Galaxy Tab A9+, `gta9pwifi/34`, two rentals)

- iOS and Android render and mix the same samples (same engine, FluidSynth gain 1.0, same
  volumes). The difference is how Android plays them.
- **Before the fix:** Aria opened a low-latency AAudio stream. The tablet gave it an MMAP
  stream (`AudioMmapOut_*`), which skips Android's mixer and effects. The system music player
  went to the deep-buffer output (`AudioOut_D`) with Samsung's "MySpace" effect (their speaker
  tuning, Dolby) inserted. Both had the same system volume (−23 dB at step 10).
- **After the first fix (normal stream):** Aria plays on `AudioOut_D`, and its measured output
  latency is about 185 ms. MySpace still attached only to the system player.
  `dumpsys audio` showed Aria's AAudio player with `sessionId:-1` (no audio session), while
  the player had session 21. Effects attach to sessions, so the likely cause is that AAudio
  only allocates a session when the app asks.
- **Second fix (tested on the third rental, below):** the playback stream asks for
  `AAUDIO_SESSION_ID_ALLOCATE`.
- Side note: desktop MuseScore runs FluidSynth at gain 4.8 (about +13.6 dB). That's not this bug
  (iOS uses 1.0 and sounds fine); it may matter for IOS-049 (quiet at max volume).

## The change

| File | What |
|---|---|
| `MuseReaderAndroid/engine/aria_engine.h`, `aria_audio_output.cpp` | `audioOutputCreate(sampleRate, playerCount, lowLatency, error)`. Playback (`lowLatency` false): `AAUDIO_PERFORMANCE_MODE_NONE`, the system's buffer, `AAUDIO_SESSION_ID_ALLOCATE`. Preview (`lowLatency` true): `LOW_LATENCY` and the 2-burst buffer, no session. |
| `MuseReaderAndroid/Aria/Sources/AriaEngine/AriaAudioOutput.swift` | `init(sampleRate:playerCount:lowLatency:)` |
| `MuseReaderAndroid/Aria/Sources/AndroidShims/AVFoundation/AVFoundation.swift` | Low latency only for engines with no players (the note preview). Only engines with players become `AVAudioSession.activeOutput`, so the preview never stands in for playback latency. |
| `MuseReaderiOS/MuseReaderiOS/Services/NativePlaybackController.swift` (shared) | Cursor latency cap 0.4 s on Android (`#if os(Android)`); iOS stays 0.12 s. |
| Notes | `MuseReaderAndroid/IOS_CHANGES.md` #167, `TO_TEST.md` "Louder playback on Android tablets", BUG-055, `MuseReaderAndroid/docs/archive/DEVICE_LAB_COSTS.md` (both rentals). |

**Checks done:** the iOS typecheck has 0 errors and 72 warnings (unchanged). The Android
engine (`scripts/build-engine.sh`) and debug APK
(`MuseReaderAndroid/Aria/.build/Android/app/outputs/apk/debug/app-debug.apk`) are built, and the
APK contains the new engine with `setSessionId`. On the Medium_Tablet emulator, playback ran on
a normal track and tap-to-hear played. The emulator has no fast path or Samsung effects, so it
proves nothing about loudness.

## Third rental (December 8, 12:46–12:52, reservation `3lf7qnmmy2i4a`, FINISHED)

The session build is on the tablet and checked:

- **Works:** Aria's playback stream has a real session (225, then 265, not `-1`), runs on
  `AudioOut_D` (deep buffer, no MMAP, latency 150–190 ms), and is float, usage media.
  Tap-to-hear opens a LOW_LATENCY MMAP stream (`AudioMmapOut_*`) with no session, and playback
  resumes normally after tapping notes.
- **Still not fixed: MySpace never attaches to Aria.** The deciding log is in audioserver,
  logged at each `startOutput`:
  `AudioPolicyEffectException: MySpaceHandler::checkDetachCondition media 1, ring 0, mp 0`, then
  "MySpace detach value 1" for Aria's AAudio stream; `... mp 1`, then "MySpaceEffect: EffectCreate
  start - session N" for Samsung's sound player (a Java `MediaPlayer`). Same output thread,
  stream type, usage and volume.
- What `mp` means is unknown. Two readings fit: "the player is a MediaPlayer", or "system_server
  already knows this player is playing". The second is possible because the Java player reports
  itself before `startOutput` (about 25 ms before the check), and AAudio reports itself after
  (7 ms after). An attempt to tell the two apart failed: Samsung's sound player pauses when Aria
  comes to the front, so nothing else was playing when Aria's stream started.
- Sending `android.media.action.OPEN_AUDIO_EFFECT_CONTROL_SESSION` for Aria's session from adb
  attached no effect.
- The `AudioOut_D` thread carries Dolby output-stage effects (`Dolby_FX` stages), which now process
  Aria's audio too, since it's off MMAP. So the session build may already sound better than
  before. Only a listen can tell.

## Still to do

1. Owner listens on a real Samsung tablet or phone (TO_TEST.md "Louder playback on Android
   tablets"). If Aria now sounds close enough, BUG-055 can be closed with this change.
2. If it's still quiet: the next experiment is a Java `AudioTrack` playback output (what
   ExoPlayer-based music apps use) instead of AAudio, then the same `checkDetachCondition` log
   check. It's a bigger change (the render callback would feed an AudioTrack write thread), so
   ask the owner first. Rentals cost about $0.15/min.
3. Ask before committing. No Claude co-author trailer, and no `/Users/...` or `/tmp` paths in
   commits.

## Rental recipe (for the next device check)

- `android device remote --project=<device lab project> create --connect gta9pwifi/34`
- Install the debug APK, push `demos/goldberg.mscz` to `/sdcard/Download/`, get its id with
  `content query --uri content://media/external/file --where "_display_name='goldberg.mscz'"`,
  and open it with `am start -a android.intent.action.VIEW -d content://media/external/file/<id>
  -n com.hdi200.ariascore/aria.skip.MainActivity --grant-read-uri-permission` (without the grant,
  Aria gets a SecurityException and shows the empty library). Package `com.hdi200.ariascore`.
- Portrait: Play (539,83), Edit (1123,83), Samsung's tip close (786,1460). The tablet may rotate
  to landscape after a relaunch: Play (768,83), Edit (1830,83).
- System-player comparison: push a WAV and `am start -a android.intent.action.VIEW -d
  file:///sdcard/Download/<name>.wav -t audio/wav` (Samsung's sound player, a MediaPlayer).
- Logs: `adb logcat -d -b all | grep -E "checkDetachCondition|startOutput\(\)|MySpaceEffect"`.
- Clean up: uninstall Aria, delete pushed files, `disconnect` and `remove` the reservation,
  check `list --all` says FINISHED, log it in `DEVICE_LAB_COSTS.md`.
