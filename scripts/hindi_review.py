#!/usr/bin/env python3
"""The Hindi sheet for a fluent reader.

  python3 scripts/hindi_review.py export            writes docs/hindi-review.csv, which opens in Numbers and Excel
  python3 scripts/hindi_review.py import <file>     reads the sheet back: better wording is taken over, the rest counts as approved

Run update-text.sh first when text in the app has changed.
"""
import csv, glob, json, re, sys

# The second one holds what the phone itself says when it asks for a permission. There the English is a text of its own.
CATALOGS, SHEET = ["App/Localizable.xcstrings", "App/InfoPlist.xcstrings"], "docs/hindi-review.csv"
COLUMNS = ["Where", "English", "Hindi", "Better Hindi (leave empty if it is right)"]
VALUE = r"%(?:\d+\$)?(?:@|lld)"


def values(text):
    """What the app fills in. The order may differ between languages, but nothing may be missing."""
    plain = re.findall(r"%(@|lld)", text)
    numbered = re.findall(r"%(\d+)\$(@|lld)", text)
    return [kind for _, kind in sorted(numbered, key=lambda v: int(v[0]))] if numbered else plain


def place(text, sources):
    parts = [re.escape(part.replace("\n", "\\n")) for part in re.split(VALUE, text)]
    pattern = re.compile('"' + r'(?:\\\([^"]*?\)+)'.join(parts) + '"')
    return next((name for name, code in sources if pattern.search(code)), "Several screens")


def load():
    return {name: json.load(open(name, encoding="utf-8")) for name in CATALOGS}


def texts(catalogs):
    """Every English text with its Hindi."""
    for name, catalog in catalogs.items():
        for key, entry in catalog["strings"].items():
            languages = entry.get("localizations", {})
            english = languages.get("en", {}).get("stringUnit", {}).get("value", key)
            yield name, english, languages.get("hi", {}).get("stringUnit")


def export():
    names = sorted(glob.glob("TailDueKit/Sources/**/*.swift", recursive=True))
    sources = [(name.split("Sources/")[1].removeprefix("Features/").removesuffix(".swift"), open(name, encoding="utf-8").read()) for name in names]
    rows = []
    for name, text, unit in texts(load()):
        if text and unit and unit["state"] != "translated":
            rows.append(["Question by the phone" if "InfoPlist" in name else place(text, sources), text, unit["value"], ""])
    # With a mark at the start, Excel shows Hindi letters too.
    with open(SHEET, "w", encoding="utf-8-sig", newline="") as file:
        csv.writer(file).writerows([COLUMNS] + sorted(rows))
    print(f"{len(rows)} texts to check in {SHEET}")


def take_back(path):
    catalogs, wrong, better, approved = load(), [], 0, 0
    known = {text: unit for _, text, unit in texts(catalogs)}
    with open(path, encoding="utf-8-sig", newline="") as file:
        for row in csv.DictReader(file):
            text, shown, new = row["English"], row["Hindi"], (row[COLUMNS[3]] or "").strip()
            unit = known.get(text)
            if not unit or unit["value"] != shown:
                wrong.append(f"Changed in the app since the sheet was made: {text}")
            elif new and values(new) != values(text):
                wrong.append(f"Something the app fills in is missing: {text} -> {new}")
            else:
                better, approved = better + bool(new), approved + (not new)
                unit.update(state="translated", value=new or shown)
    for name, catalog in catalogs.items():
        with open(name, "w", encoding="utf-8") as file:
            file.write(json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : ")))
    print(f"{better} improved, {approved} approved, {len(wrong)} not taken over", *wrong, sep="\n")


if __name__ == "__main__":
    if sys.argv[1:] == ["export"]:
        export()
    elif len(sys.argv) == 3 and sys.argv[1] == "import":
        take_back(sys.argv[2])
    else:
        sys.exit(__doc__)
