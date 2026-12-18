#!/usr/bin/env python3
"""Rebuilds the collected license files in MuseReaderiOS/Resources/Legal.

Run it after moving to another engine or Qt version, or after adding a library:

    python3 MuseReaderiOS/scripts/update-legal-notices.py

EngineLibraries-Licenses.txt and EngineFonts-Licenses.txt come from this repository.
Qt-ThirdParty-Licenses.txt is read from Qt's own attribution files at the QT_TAGS
below, and Android-Licenses.txt partly from the libraries' repositories, so the script
needs the network. Skip's license is copied from the vendored package.
"""
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LEGAL = ROOT / "MuseReaderiOS/MuseReaderiOS/Resources/Legal"
GLOBAL_LIBS = ROOT / "src/framework/global/thirdparty"
RULE = "=" * 72

# The Qt versions the apps ship: iOS first, then Android.
QT_TAGS = ["v6.11.0", "v6.11.1"]
QT_MODULES = ["qtbase", "qtsvg", "qtdeclarative"]
# Parts of Qt that never reach the iOS or Android app.
QT_SKIP = re.compile(
    r"/(wayland|wintab|xcb|wasm|gradle|D3D12MemoryAllocator|sqlite|dbus|vulkan|testlib|testinternal|cocoa)/")


def fetch(url):
    # curl, because it uses the Mac's own certificates.
    result = subprocess.run(["curl", "-fsSL", "--retry", "3", url], check=True, capture_output=True)
    return result.stdout.decode("utf-8", errors="replace")


def section(title, *body):
    return "\n".join([RULE, title, RULE, "", *[part.strip("\n") + "\n" for part in body if part]])


def comment_block(path, start, strip):
    """The comment holding `start` in a source file, without its comment marks."""
    for block in re.findall(r"/\*.*?\*/", path.read_text(encoding="utf-8"), re.S):
        if start in block:
            lines = [re.sub(strip, "", line) for line in block.splitlines()]
            return "\n".join(lines).strip("/* \n") + "\n"
    raise SystemExit(f"license text not found in {path}")


def write(name, intro, sections):
    text = intro.strip() + "\n\n" + "\n".join(sections)
    (LEGAL / name).write_text("\n".join(line.rstrip() for line in text.splitlines()) + "\n", encoding="utf-8")
    print(f"{name}: {len(sections)} sections, {len(text) // 1024} KB")


def engine_libraries():
    def kors(name):
        return (GLOBAL_LIBS / name / "LICENSE").read_text(encoding="utf-8")

    write("EngineLibraries-Licenses.txt",
          "Small libraries included in Aria's MuseScore engine, with their licenses.",
          [section("pugixml", comment_block(GLOBAL_LIBS / "pugixml/pugixml.hpp",
                                            "Permission is hereby granted", r"^\s*\*? ?")),
           section("picojson", comment_block(GLOBAL_LIBS / "picojson/picojson.h",
                                             "Redistribution and use", r"^\s*\*? ?")),
           section("dtl (Diff Template Library)", (ROOT / "thirdparty/dtl/COPYING").read_text(encoding="utf-8")),
           section("IntervalTree", (ROOT / "thirdparty/intervaltree/LICENSE").read_text(encoding="utf-8")),
           section("UTF8-CPP", "Copyright 2006-2016 Nemanja Trifunovic",
                   (GLOBAL_LIBS / "utfcpp/LICENSE").read_text(encoding="utf-8"))]
          + [section(f"{name} by Igor Korsukov", kors(name)) for name in
             ("kors_async", "kors_logger", "kors_modularity", "kors_msgpack", "kors_profiler", "kors_rpcqueue")])


def engine_fonts():
    campania = (ROOT / "fonts/campania/LICENSE").read_text(encoding="utf-8")
    ofl = campania[campania.index("SIL OPEN FONT LICENSE"):]
    ofl = ofl[:ofl.index("-" * 20)] + ofl[ofl.index("PREAMBLE"):]
    write("EngineFonts-Licenses.txt",
          "Fonts included with Aria's MuseScore engine that have no license file of their own in this app.\n"
          "Leland, Edwin, Bravura, Petaluma, MuseJazz, Finale Maestro, Finale Broadway and the stand-in\n"
          "text fonts have separate license files.",
          [section("Fonts under the SIL Open Font License 1.1",
                   "Campania: Copyright (c) 2019, Marc Sabatella, with Reserved Font Name Campania.",
                   "Gootville: designed by Grzegorz Pruchniakowski. Based on Gonville by Simon Tatham. The Gootville "
                   "templates are based on SMuFL and Bravura, designed by Daniel Spreadbury at Steinberg.",
                   "MScore and MScore Text: Copyright (c) 2013-2018 Werner Schweer, John Pirie, Matt McClinch and "
                   "others, https://musescore.org, with Reserved Font Names MScore and MScore Text.",
                   "MScoreTabulature and MScoreBC: Copyright (c) 2012-15, Maurizio M. Gavioli, with Reserved Font "
                   "Names MScoreTabulature and MScoreBC.",
                   ofl),
           section("FreeSerif and FreeSans (GNU FreeFont)",
                   "Copyright 2002, 2003, 2005, 2008, 2009, 2010, 2012 GNU FreeFont contributors.",
                   "GNU FreeFont is free software: you can redistribute it and/or modify it under the terms of the "
                   "GNU General Public License as published by the Free Software Foundation, either version 3 of the "
                   "License, or (at your option) any later version.",
                   "As a special exception, if you create a document which uses this font, and embed this font or "
                   "unaltered portions of this font into the document, this font does not by itself cause the "
                   "resulting document to be covered by the GNU General Public License. This exception does not "
                   "however invalidate any other reasons why the document might be covered by the GNU General Public "
                   "License. If you modify this font, you may extend this exception to your version of the font, but "
                   "you are not obligated to do so. If you do not wish to do so, delete this exception statement from "
                   "your version.",
                   "The GNU General Public License version 3 is in GPL-3.0.txt. Font sources: the fonts folder of "
                   "https://github.com/hdi200/aria")])


def qt_third_party():
    entries = {}
    for tag in QT_TAGS:
        for module in QT_MODULES:
            raw = f"https://raw.githubusercontent.com/qt/{module}/{tag}/"
            tree = json.loads(fetch(f"https://api.github.com/repos/qt/{module}/git/trees/{tag}?recursive=1"))
            paths = {item["path"] for item in tree["tree"]}
            for path in sorted(paths):
                if not (path.startswith("src/") and path.endswith("qt_attribution.json")) or QT_SKIP.search("/" + path):
                    continue
                folder = path.rsplit("/", 1)[0]
                items = json.loads(fetch(raw + path), strict=False)
                for item in items if isinstance(items, list) else [items]:
                    if item["Id"] in entries:
                        continue
                    files = item.get("LicenseFiles") or [item["LicenseFile"]] if (
                        item.get("LicenseFiles") or item.get("LicenseFile")) else []
                    texts = []
                    for name in files:
                        parts = []
                        for piece in (folder + "/" + name).split("/"):
                            parts = parts[:-1] if piece == ".." else parts + [piece]
                        texts.append("/".join(parts))
                    if not texts:
                        texts = [f"LICENSES/{spdx}.txt" for spdx in
                                 re.findall(r"[\w.-]+", item.get("LicenseId", "")) if f"LICENSES/{spdx}.txt" in paths]
                    copyright_text = item.get("Copyright", "")
                    if item.get("CopyrightFile"):
                        copyright_text = fetch(raw + folder + "/" + item["CopyrightFile"])
                    if isinstance(copyright_text, list):
                        copyright_text = "\n".join(copyright_text)
                    entries[item["Id"]] = (item["Name"], item.get("License", ""), copyright_text,
                                           [fetch(raw + text) for text in texts])
                    if not texts:
                        print(f"  no license text for {item['Id']} ({item.get('LicenseId')})")
    seen, sections = {}, []
    for name, license_name, copyright_text, texts in sorted(entries.values(), key=lambda entry: entry[0].lower()):
        body = []
        for text in texts:
            key = re.sub(r"\s+", " ", text)
            if key in seen:
                body.append(f"The license text is the same as for {seen[key]}.")
            else:
                seen[key] = name
                body.append(text)
        sections.append(section(name, f"License: {license_name}", copyright_text, *body))
    versions = " and ".join(tag.lstrip("v") for tag in QT_TAGS)
    write("Qt-ThirdParty-Licenses.txt",
          f"Third-party code inside the Qt {versions} modules Aria uses, as listed by Qt, with licenses.", sections)


def android():
    apache = (LEGAL / "copisteria-Apache-2.0.txt").read_text(encoding="utf-8")
    assert "Apache License" in apache
    write("Android-Licenses.txt",
          "Libraries included in the Android app.",
          [section("Libraries under the Apache License 2.0",
                   "AndroidX and Jetpack Compose, Material icons, Accompanist, Firebase encoders: "
                   "The Android Open Source Project and Google LLC.",
                   "Kotlin, kotlinx.coroutines and kotlinx.serialization: JetBrains s.r.o. and contributors.",
                   "OkHttp and Okio: Square, Inc.",
                   "Coil: Coil Contributors.",
                   "AndroidSVG: Paul LeBeau, Cave Rock Software Ltd.",
                   "ComposeReorderable: Andre Classen.",
                   "swift-jni and swift-android-native: the Skip project and contributors. Aria changes swift-jni; "
                   "the changed source is in MuseReaderAndroid/Aria/Vendor at https://github.com/hdi200/aria",
                   "Swift runtime, Foundation, Dispatch (Apache License 2.0 with Runtime Library Exception): "
                   "Apple Inc. and the Swift project authors.",
                   apache),
           section("commonmark-java", fetch(
               "https://raw.githubusercontent.com/commonmark/commonmark-java/main/LICENSE.txt")),
           section("ICU, used by Swift's Foundation", fetch(
               "https://raw.githubusercontent.com/unicode-org/icu/main/LICENSE"))])
    skip = ROOT / "MuseReaderAndroid/Aria/Vendor/skip-ui/LICENSE.txt"
    (LEGAL / "Skip-MPL-2.0.txt").write_text(skip.read_text(encoding="utf-8"), encoding="utf-8")


if __name__ == "__main__":
    engine_libraries()
    engine_fonts()
    android()
    qt_third_party()
