#!/usr/bin/env python3
"""Keep the String Catalogs in sync with the code.

Usage (after an xcodebuild build with -derivedDataPath build/dd):
    python3 scripts/l10n.py [--fr translations.json]

- Adds every key the compiler extracted (*.stringsdata) to its target's Localizable.xcstrings.
- Removes keys no longer used in code.
- Applies French translations from the JSON file. A value is either a string, or for plurals
  {"en": {"one": "...", "other": "..."}, "fr": {"one": "...", "other": "..."}}.
- Prints keys that still miss a French translation and exits 1 if there are any.
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build", "dd")
TARGETS = {
    "StillBit": "StillBit/Resources/Localizable.xcstrings",
    "StillBitMonitor": "Extensions/Monitor/Localizable.xcstrings",
    "StillBitShieldConfig": "Extensions/ShieldConfig/Localizable.xcstrings",
    "StillBitShieldAction": "Extensions/ShieldAction/Localizable.xcstrings",
    "StillBitReport": "Extensions/Report/Localizable.xcstrings",
    "StillBitWidget": "Extensions/Widget/Localizable.xcstrings",
}


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def localization(value):
    if isinstance(value, dict):  # plural variations
        return {"variations": {"plural": {k: unit(v) for k, v in value.items()}}}
    return unit(value)


def extracted_keys(target):
    keys = set()
    pattern = os.path.join(BUILD, "Build", "Intermediates.noindex", "StillBit.build", "*", f"{target}.build", "**", "*.stringsdata")
    for path in glob.glob(pattern, recursive=True):
        with open(path) as f:
            data = json.load(f)
        for entry in data.get("tables", {}).get("Localizable", []):
            keys.add(entry["key"])
    return keys


def main():
    fr = {}
    if "--fr" in sys.argv:
        with open(sys.argv[sys.argv.index("--fr") + 1]) as f:
            fr = json.load(f)

    missing_total = 0
    for target, rel in TARGETS.items():
        path = os.path.join(ROOT, rel)
        with open(path) as f:
            catalog = json.load(f)
        strings = catalog.setdefault("strings", {})
        keys = extracted_keys(target)

        for key in keys:
            entry = strings.setdefault(key, {})
            entry.pop("extractionState", None)
        # Keys no longer used in code are dropped (the code is the source of truth).
        for key in [k for k, e in strings.items() if k not in keys and e.get("extractionState") != "manual"]:
            del strings[key]

        for key, entry in strings.items():
            if key not in fr:
                continue
            value = fr[key]
            locs = entry.setdefault("localizations", {})
            if isinstance(value, dict) and "fr" in value:
                if "en" in value:
                    locs["en"] = localization(value["en"])
                locs["fr"] = localization(value["fr"])
            else:
                locs["fr"] = localization(value)

        missing = sorted(k for k, e in strings.items()
                         if e.get("extractionState") != "stale" and "fr" not in e.get("localizations", {})
                         and e.get("shouldTranslate", True))
        if missing:
            missing_total += len(missing)
            print(f"{target}: {len(missing)} missing fr")
            for k in missing:
                print(f"  {json.dumps(k, ensure_ascii=False)}")

        catalog["strings"] = dict(sorted(strings.items(), key=lambda kv: kv[0].lower()))
        with open(path, "w") as f:
            json.dump(catalog, f, ensure_ascii=False, indent=2)
            f.write("\n")

    if missing_total == 0:
        print("All catalogs complete (en, fr).")
    sys.exit(1 if missing_total else 0)


if __name__ == "__main__":
    main()
