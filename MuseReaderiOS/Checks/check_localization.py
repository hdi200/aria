#!/usr/bin/env python3
"""Check the shared Aria catalogs and platform language declarations."""
from collections import Counter
import json
from pathlib import Path
import plistlib
import re
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
IOS = ROOT / "MuseReaderiOS"
APP = IOS / "MuseReaderiOS"
ANDROID = ROOT / "MuseReaderAndroid"
CATALOGS = APP / "Resources/AriaLocalization.bundle"
LANGUAGES = "en pl de fr es it nl sv cs ja ko ru".split()
ANDROID_XML = "{http://schemas.android.com/apk/res/android}"


def unique_object(pairs):
    result = dict(pairs)
    assert len(result) == len(pairs), "Duplicate localization key"
    return result


def read_catalog(language):
    return json.loads((CATALOGS / f"{language}.json").read_text(encoding="utf-8"),
                      object_pairs_hook=unique_object)


def placeholders(text):
    return Counter(re.findall(r"\{[0-9]+\}", text))


def read_usage():
    keys = set()
    directories = [APP, ANDROID / "Aria/Sources/AriaSkip"]
    for directory in directories:
        for source in directory.rglob("*.swift"):
            text = source.read_text(encoding="utf-8")
            for method, literal in re.findall(
                    r'AriaStrings\.(text|count)\(("(?:[^"\\]|\\.)*")', text):
                key = json.loads(literal)
                if method == "count":
                    keys.update(f"{key}.{suffix}" for suffix in ("one", "few", "many", "other"))
                else:
                    keys.add(key)
    return keys


def check_labels_use_catalog(path, labels):
    source = (APP / path).read_text(encoding="utf-8")
    localized_calls = r'AriaStrings\.text\(\s*("(?:[^"\\]|\\.)*")\s*\)'
    localized = {json.loads(literal) for literal in re.findall(localized_calls, source)}
    remaining = re.sub(localized_calls, "", source)
    for label in labels:
        assert label in localized, (path, label, "missing localization call")
        assert json.dumps(label, ensure_ascii=False) not in remaining, (path, label, "raw UI label")


english = read_catalog("en")
assert read_usage() == english.keys(), "Catalog and UI call sites differ"
check_labels_use_catalog("App/MuseReaderAppModel.swift", ["Importing score…"])
check_labels_use_catalog("Views/LibraryView.swift", ["Importing score…"])
check_labels_use_catalog("Views/UpdateNoticeSheet.swift", ["Next", "Continue", "Skip", "Add to beat"])
for language in LANGUAGES:
    catalog = read_catalog(language)
    assert english.keys() == catalog.keys(), language
    for key, value in catalog.items():
        assert isinstance(value, str) and value.strip(), (language, key)
        assert placeholders(value) == placeholders(english[key]), (language, key)
        assert "\ufffd" not in value, (language, key)

for language, script in (("ru", r"[А-Яа-яЁё]"), ("ja", r"[ぁ-ゟァ-ヿ]"), ("ko", r"[가-힣]")):
    assert re.search(script, read_catalog(language)["Restore Purchases"]), language

plist = plistlib.loads((IOS / "Aria-Info.plist").read_bytes())
assert plist["CFBundleLocalizations"] == LANGUAGES
locale_config = ANDROID / "Aria/Android/app/src/main/res/xml/aria_locales.xml"
assert [node.attrib[ANDROID_XML + "name"] for node in ET.parse(locale_config).getroot()] == LANGUAGES
assets = ANDROID / "Aria/Android/app/ios-assets/ios"
assert assets.resolve() == (APP / "Resources").resolve()
print(f"{len(english)} keys validated across {len(LANGUAGES)} catalogs, including English")
