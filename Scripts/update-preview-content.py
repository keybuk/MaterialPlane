#!/usr/bin/env python3
"""Update the subset of 5etools data bundled for Xcode Previews.

Usage:
    Scripts/update-preview-content.py <5etools-src> [SOURCE:Name ...]

<5etools-src> is a checkout or extracted release of
https://github.com/5etools-mirror-3/5etools-src.

Every creature already in the preview subset is refreshed from <5etools-src>,
and any creatures given as SOURCE:Name (e.g. "XMM:Adult Red Dragon") are added.
The bestiary index is rewritten to list only the sources present in the subset.
A source of the preview content's own, such as "$MP", isn't in <5etools-src>, so
its file is kept as it is.
The lore about creatures isn't part of the subset, so its index lists no files.

Creatures are copied verbatim, so the subset parses exactly as real 5etools data
does. A creature that uses "_copy" brings the creature it copies into the
subset, and the creature templates that the creatures apply are written too.
"""

import json
import sys
from pathlib import Path

PREVIEW_DATA = Path(__file__).resolve().parent.parent / "MaterialPlane" / "Preview Content" / "5etools.bundle"
BESTIARY = Path("data") / "bestiary"
TEMPLATES = BESTIARY / "template.json"


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent="\t", ensure_ascii=False)
        f.write("\n")


def templates_in(value):
    """Yield the (source, name) of every template named anywhere in a creature or template."""
    if isinstance(value, dict):
        for template in value.get("_templates", []):
            yield template["source"], template["name"]
        for child in value.values():
            yield from templates_in(child)
    elif isinstance(value, list):
        for child in value:
            yield from templates_in(child)


def main(argv):
    if len(argv) < 2:
        sys.exit(__doc__)

    source_root = Path(argv[1])
    source_index = load(source_root / BESTIARY / "index.json")

    # Creatures to include, by source, and the files of the preview content's own sources.
    wanted = {}
    own = {}
    preview_index_path = PREVIEW_DATA / BESTIARY / "index.json"
    if preview_index_path.exists():
        for source, filename in load(preview_index_path).items():
            bestiary = load(PREVIEW_DATA / BESTIARY / filename)
            if source in source_index:
                wanted.setdefault(source, []).extend(m["name"] for m in bestiary["monster"])
            else:
                own[source] = (filename, bestiary)

    for arg in argv[2:]:
        source, sep, name = arg.partition(":")
        if not sep:
            sys.exit(f"Expected SOURCE:Name, got {arg!r}")
        if name not in wanted.setdefault(source, []):
            wanted[source].append(name)

    # Creatures of each source in <5etools-src>, by name.
    by_source = {}

    def creatures(source):
        if source not in by_source:
            if source not in source_index:
                sys.exit(f"Unknown source {source!r}")
            bestiary = load(source_root / BESTIARY / source_index[source])
            by_source[source] = {m["name"]: m for m in bestiary["monster"] if m.get("source") == source}
        return by_source[source]

    # A copy needs the creature it copies, which may be a copy itself, and may be in another source.
    pending = [(source, name) for source, names in wanted.items() for name in names]
    for _, bestiary in own.values():
        for copy in (m["_copy"] for m in bestiary["monster"] if "_copy" in m):
            if copy["source"] in own:
                continue
            if copy["name"] not in wanted.setdefault(copy["source"], []):
                wanted[copy["source"]].append(copy["name"])
                pending.append((copy["source"], copy["name"]))
    while pending:
        source, name = pending.pop()
        if name not in creatures(source):
            sys.exit(f"Not found in {source}: {name}")

        copy = creatures(source)[name].get("_copy")
        if copy and copy["name"] not in wanted.setdefault(copy["source"], []):
            wanted[copy["source"]].append(copy["name"])
            pending.append((copy["source"], copy["name"]))

    preview_index = {}
    wanted_templates = set()
    for source, names in sorted(wanted.items()):
        filename = source_index[source]
        bestiary = load(source_root / BESTIARY / filename)

        subset = dict(bestiary)
        subset["monster"] = [creatures(source)[name] for name in sorted(names)]
        save(PREVIEW_DATA / BESTIARY / filename, subset)
        preview_index[source] = filename
        wanted_templates.update(templates_in(subset["monster"]))

        print(f"{source}: {len(names)} creatures")

    for source, (filename, bestiary) in own.items():
        preview_index[source] = filename
        wanted_templates.update(templates_in(bestiary["monster"]))

    save(preview_index_path, dict(sorted(preview_index.items())))
    save(PREVIEW_DATA / BESTIARY / "fluff-index.json", {})

    # A template may be a copy of another template in the same file.
    templates = load(source_root / TEMPLATES)
    by_uid = {(t["source"], t["name"]): t for t in templates["monsterTemplate"]}
    pending = list(wanted_templates)
    while pending:
        uid = pending.pop()
        if uid not in by_uid:
            sys.exit(f"Template not found in {uid[0]}: {uid[1]}")

        copy = by_uid[uid].get("_copy")
        if copy and (copy["source"], copy["name"]) not in wanted_templates:
            wanted_templates.add((copy["source"], copy["name"]))
            pending.append((copy["source"], copy["name"]))

    subset = {key: value for key, value in templates.items() if key != "legendaryGroupTemplate"}
    subset["monsterTemplate"] = [t for t in templates["monsterTemplate"] if (t["source"], t["name"]) in wanted_templates]
    save(PREVIEW_DATA / TEMPLATES, subset)

    print(f"{len(wanted_templates)} templates")

if __name__ == "__main__":
    main(sys.argv)
