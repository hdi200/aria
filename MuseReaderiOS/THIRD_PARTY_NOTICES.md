# Third-Party Notices

Aria includes code and assets from the MuseScore Studio source tree and several third-party projects. This file is a release-facing notice summary; keep the original license files with the source release and in the app bundle.

## MuseScore Studio

- Component: MuseScore Studio notation, engraving, MusicXML, playback, and render-core-derived code.
- Location: parent MuseScore source tree, `sandbox/engraving`, and the iOS bridge.
- License: GNU General Public License version 3.
- Copyright: MuseScore Limited and contributors.
- Notice: Aria includes GPLv3-covered MuseScore-derived code. Preserve the GPLv3 license text, notices, and corresponding source availability for public builds.

## FluidSynth

- Component: SoundFont synthesis code used by the render core.
- Location: `src/framework/audio/thirdparty/fluidsynth`.
- License: GNU Lesser General Public License version 2.1.

## FreeType

- Component: Font rendering.
- Location: `src/framework/draw/thirdparty/freetype`.
- License: FreeType License or GPL-compatible option, as described in `FreeType-LICENSE.txt`.

## Engine libraries

- Components: pugixml and the kors libraries (MIT), picojson and dtl (BSD), IntervalTree (MIT), UTF8-CPP (Boost).
- Location: `src/framework/global/thirdparty` and `thirdparty`.
- Bundled file: `Resources/Legal/EngineLibraries-Licenses.txt`, built by `scripts/update-legal-notices.py`.

## Music and text fonts

- Components: Leland, Edwin, Bravura, Petaluma, MuseJazz, Finale Maestro, Finale Broadway, Campania, Gootville,
  MScore, MScoreTabulature and MScoreBC under the SIL Open Font License 1.1; FreeSerif and FreeSans (GNU FreeFont)
  under GPLv3 or later with a font exception.
- Location: `fonts` (compiled into the engine) and `MuseReaderiOS/MuseReaderiOS/Resources/Fonts`.
- Bundled files: the `-OFL-LICENSE.txt` files in `Resources/Fonts`, and `Resources/Legal/EngineFonts-Licenses.txt`.

## Stand-in text fonts

- Component: open-licensed fonts drawn when a score names a desktop font the device lacks
  (Arial, Times New Roman, Courier New, Calibri, Cambria, Arial Black). The score keeps its
  font name. Compiled into the render core from `sandbox/engraving/fonts/` (see its README).
- Liberation Sans, Liberation Serif, Liberation Mono 2.1.5: copyright 2010 Google Corporation
  (reserved font names Arimo, Tinos and Cousine) and 2012 Red Hat, Inc. (reserved font name
  Liberation).
- Carlito: copyright 2013 The Carlito Project Authors; reserved font name Carlito.
- Caladea: copyright 2012 The Caladea Project Authors.
- Archivo Black: copyright 2017 The Archivo Black Project Authors.
- License: SIL Open Font License 1.1 for all; the fonts are unmodified. License texts are in
  each font's folder and in `MuseReaderiOS/MuseReaderiOS/Resources/Legal/`.

## MuseScore General SoundFonts

- Component: `MuseScore_General.sf2` (MuseScore_General v0.2).
- Location: `MuseReaderiOS/MuseReaderiOS/Resources`.
- Notice embedded in the SoundFont metadata: MuseScore General is by Frank Wen, Michael Cowgill, and S. Christian Collins and is released under the MIT license.
- Bundled license files: `MuseScore_General-License.md` and `MuseScore_General_HQ-License.md`.

## Score Templates

- Component: bundled MuseScore score templates and template settings.
- Location: `MuseReaderiOS/MuseReaderiOS/Resources/ScoreTemplates.bundle`.
- License: distributed as part of the MuseScore Studio GPLv3 source tree unless a more specific upstream license applies to an individual file.

## Qt

- Component: Qt 6.11.0 (iOS) and 6.11.1 (Android), the open-source edition, unmodified.
- License: GNU General Public License version 3. Copyright The Qt Company Ltd. and other contributors.
- Source: https://download.qt.io/archive/qt/6.11/
- Build with the open-source Qt packages from https://download.qt.io.
- Bundled files: `Resources/Legal/Qt-NOTICE.txt` and `Resources/Legal/Qt-ThirdParty-Licenses.txt` (code by others
  inside Qt). When the Qt version changes, update the notice, `OpenSourceLegalView.swift` and `QT_TAGS` in
  `scripts/update-legal-notices.py`.

## Android libraries

- Skip (Mozilla Public License 2.0): `Resources/Legal/Skip-MPL-2.0.txt`. Changed packages are in
  `MuseReaderAndroid/Aria/Vendor`.
- AndroidX, Kotlin, Swift, OkHttp, Okio, Coil, AndroidSVG, commonmark-java, ICU and others:
  `Resources/Legal/Android-Licenses.txt`.
- Google Play Billing, Play In-App Review, Play In-App Updates and ML Kit Document Scanner: copyright Google LLC, under
  Google's terms.

## ScoreScanner / ScannerCore

- Component: ScoreScanner's ScannerCore Swift package, version 0.1.32, used for sheet-music scanning.
- Source and exact release: https://github.com/hdi200/ScoreScanner/tree/0.1.32
- License: GNU General Public License version 3 for original code, copyright 2026 Jack Gruber. Third-party code and model assets retain their original licenses below.
- Source release includes the Swift reader, ONNX model assets, tests, package manifest, model training/export scripts and vendor provenance. Keep the tag publicly available for the shipped build.
- Bundled notice: `Resources/Legal/ScoreScanner-NOTICE.txt`; license text: `Resources/Legal/GPL-3.0.txt`.

## copisteria and copista-2m (score scanning)

- Component: KobiMusic's copisteria optical music reader and its copista-2m models, ported to Swift in the ScoreScanner package (`ScannerCore`), used by Aria's Scan.
- Source: https://github.com/kobimusic/copisteria
- License: Apache License 2.0. Copyright 2026 KobiMusic.
- Bundled files: `Resources/Legal/copisteria-Apache-2.0.txt` and `Resources/Legal/copisteria-NOTICE.txt` (the NOTICE asks that KobiMusic be credited and the repository linked).

## PaddleOCR PP-OCRv6 (score scanning, chord names and page text)

- Component: PaddleOCR's PP-OCRv6 small text recognition model, fine-tuned on chord symbols and exported to ONNX in the ScoreScanner package (`ScannerCore`, `chord_rec.onnx`), used by Aria's Scan to read chord names.
- Source: https://github.com/PaddlePaddle/PaddleOCR
- Component, text: the same model as released (unmodified weights), exported to ONNX (`text_rec.onnx`), reads the title, composer, tempo and staff text.
- License: Apache License 2.0. Copyright PaddlePaddle Authors. The chord reader's weights are a modified version (trained further on synthetic chord-symbol images).
- Bundled files: `Resources/Legal/copisteria-Apache-2.0.txt` (the Apache License 2.0 text) and `Resources/Legal/PaddleOCR-NOTICE.txt`.

## ONNX Runtime (score scanning)

- Component: ONNX Runtime 1.27.0 (Microsoft's official iOS binary and Objective-C bindings), which runs the copista-2m models and the chord reader.
- Source: https://github.com/microsoft/onnxruntime
- License: MIT License. Copyright (c) Microsoft Corporation.
- Bundled file: `Resources/Legal/ONNXRuntime-MIT.txt`.

