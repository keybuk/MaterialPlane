#!/usr/bin/env python3
"""Update the subset of 5etools data bundled for Xcode Previews.

Usage:
    Scripts/update-preview-content.py <5etools-src> [SOURCE:Name ...]

<5etools-src> is a checkout or extracted release of
https://github.com/5etools-mirror-3/5etools-src.

Every creature already in the preview subset is refreshed from <5etools-src>,
and any creatures given as SOURCE:Name (e.g. "XMM:Adult Red Dragon") are added.
The bestiary index is rewritten to list only the sources present in the subset.

Creatures are copied verbatim, so the subset parses exactly as real 5etools data
does. Creatures that use "_copy" are not resolved; add their base creature too.
"""

import json
import sys
from pathlib import Path

PREVIEW_DATA = Path(__file__).resolve().parent.parent / "MaterialPlane" / "Preview Content" / "5etools.bundle"
BESTIARY = Path("data") / "bestiary"


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent="\t", ensure_ascii=False)
        f.write("\n")


def main(argv):
    if len(argv) < 2:
        sys.exit(__doc__)

    source_root = Path(argv[1])
    source_index = load(source_root / BESTIARY / "index.json")

    # Creatures to include, by source.
    wanted = {}
    preview_index_path = PREVIEW_DATA / BESTIARY / "index.json"
    if preview_index_path.exists():
        for source, filename in load(preview_index_path).items():
            bestiary = load(PREVIEW_DATA / BESTIARY / filename)
            wanted.setdefault(source, []).extend(m["name"] for m in bestiary["monster"])

    for arg in argv[2:]:
        source, sep, name = arg.partition(":")
        if not sep:
            sys.exit(f"Expected SOURCE:Name, got {arg!r}")
        if name not in wanted.setdefault(source, []):
            wanted[source].append(name)

    preview_index = {}
    for source, names in sorted(wanted.items()):
        if source not in source_index:
            sys.exit(f"Unknown source {source!r}")

        filename = source_index[source]
        bestiary = load(source_root / BESTIARY / filename)
        by_name = {m["name"]: m for m in bestiary["monster"] if m.get("source") == source}

        missing = [name for name in names if name not in by_name]
        if missing:
            sys.exit(f"Not found in {source}: {', '.join(missing)}")

        subset = dict(bestiary)
        subset["monster"] = [by_name[name] for name in sorted(names)]
        save(PREVIEW_DATA / BESTIARY / filename, subset)
        preview_index[source] = filename

        print(f"{source}: {len(names)} creatures")

    save(preview_index_path, preview_index)


if __name__ == "__main__":
    main(sys.argv)
