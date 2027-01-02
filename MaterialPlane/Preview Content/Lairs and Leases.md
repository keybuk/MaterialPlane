# Lairs & Leases

The Preview Content, and the content the tests use, is a small 5etools archive for *Lairs & Leases*, a game almost,
but not quite, entirely unlike D&D. This file explains the game so that more content can be written in the same
theme. The real 5etools data is tested elsewhere, so nothing here needs to be real. Keep it that way: write every
entry new. Don't copy or paraphrase text from a real book.

## The premise

*Lairs & Leases* is the tabletop game of fantasy property management. The heroes are letting agents, surveyors and
bookkeepers who clear dungeons so the dungeons can be let again. The monsters are sitting tenants, squatters and
landlords, and the biggest monster of all is the tax year. Spells are mostly paperwork, which is the most powerful
magic of all.

The humour is gentle and dry. Most jokes come from treating dungeon life as renting: rent, deposits, notices,
inspections, queues, forms in triplicate, and taxes, which always come back. A stat block stays a working stat
block. The joke goes in a name, a trait or one line of lore, and the numbers still make sense for the challenge
rating.

Some running jokes:

- Nothing is certain except death and the Taxrasque, which wakes once a year and eats a tenth of everything.
- Deposits are never returned in full. The Gelatinous Lodger keeps whatever it engulfs "until the inspection".
- Landlords need an invitation and 24 hours' written notice to come in.
- The Served condition means you have been given notice. Audited means you can't spend money.
- Elves are damp.

## Sources

The sources mirror the structure of the real archive, so that every case the code handles has an example: two
editions of the core books, a supplement that copies creatures and adds variants to another book's creatures, a
setting book and an adventure. A source published before 2024-09-17 is for the legacy edition.

| Identifier | Name | Kind | Published | Mirrors |
| --- | --- | --- | --- | --- |
| `TH` | Tenant's Handbook (2014) | core book | 2014-08-19 | Player's Handbook |
| `MF` | Monster Manifest (2014) | core book | 2014-09-30 | Monster Manual |
| `LG` | Landlord's Guide (2014) | core book | 2014-12-09 | Dungeon Master's Guide |
| `CoSt` | Curse of Strata | adventure | 2016-03-15 | an adventure with a map |
| `VVC` | Volumes of Vague Complaints | supplement | 2016-11-15 | a supplement |
| `ERLA` | Everrent: Rising from the Last Audit | setting book | 2019-11-19 | a setting book |
| `XTH` | Tenant's Handbook (2024) | core book | 2024-09-17 | Player's Handbook (2024) |
| `XLG` | Landlord's Guide (2024) | core book | 2024-11-12 | Dungeon Master's Guide (2024) |
| `XMF` | Monster Manifest (2025) | core book | 2025-02-18 | Monster Manual (2025) |

Identifiers are letters and numbers only, because the 5etools schema allows nothing else. `Catalog.preview` lists
the same sources, names and editions as `data/books.json` and `data/adventures.json`, with counts from
`search/index.json`.

## What each case is shown by

Tests and previews rely on these. Keep them when adding content, and add a new case beside them rather than
changing one.

- **Both editions of one creature:** most creatures are in both `MF` and `XMF` under the same name, with
  `reprintedAs` on the legacy one. *Adult Red Tape Dragon* is the usual example.
- **A creature only in one edition:** *Tenant* is only in `MF`. *Goblin Bailiff Boss* is only in `XMF`.
- **Versions of a creature:** *Conveyancer* (`MF`) has a `_versions` entry, *Conveyancer (Familiar)*.
- **A version from another source:** *Beholden* (`MF`) has a variant inset from `VVC` with a `_version`, which makes
  *Beholden (Variant Abilities)* (`VVC`).
- **Copies from another source:** *Gary* (`VVC`) copies *Tenant* (`MF`) and applies the *Damp Elf* template (`TH`),
  which adds spellcasting. *Beholden Debt Collector* (`VVC`) copies *Beholden* (`MF`) with a `_mod`. *Baron Strata*
  (`CoSt`) copies *Vampire Landlord* (`MF`).
- **Required sources:** `VVC` and `CoSt` require `MF` through `_meta.dependencies`. `ERLA` requires `MF` only
  through its lore, where *Imp Auditor* copies the lore of *Lich Assessor*.
- **A template that copies another:** *Mouldy Elf* copies *Damp Elf*.
- **Legendary groups:** the dragon, the beholden, the lich assessor and the vampire landlord have them in both
  editions. *Baron Strata (Rent-Controlled)* (`CoSt`) copies *Baron Strata*'s group and applies the
  *Rent-Controlled Lair* legendary group template (`VVC`).
- **Lore:** the lore of `MF` and `XMF` creatures, with `_copy` chains (*Adult Red Tape Dragon* → *Red Tape Dragon*
  → *Bureaucratic Dragons* → *Dragons*), spell lore and item lore. The lore of the objects, the *Houseboat*, and
  the modern trap and hazard is text only, and the modern *Bailiff's Battering Ram* copies the lore of the legacy
  one.
- **Tokens:** `hasToken` is set only on the creatures that have a token image in `img/bestiary/tokens/`, and on
  *Bailiff's Battering Ram* and the *Houseboat* (`LG`), which have none, like a mirror whose images are missing.
- **Covers:** every book and adventure names a cover in `img/covers/`, and all but *Volumes of Vague Complaints*
  have one, so a cover that is missing is shown too.
- **Maps in the text:** chapter 1 of *Curse of Strata* holds the tax office map, with a 50-pixel grid, and a
  gallery with its player version and an image that isn't a map. The first chapter of the *Landlord's Guide (2014)*
  holds a map of a rental dungeon, with a 70-pixel grid.
- **Magic items made from mundane ones:** *Overdue Weapon* (`LG`) makes *Overdue Rolled Newspaper* from the
  *Rolled Newspaper* (`TH`), but not from the *Tape Measure*, which isn't a weapon. Its loot tables come from the
  variant and from `linkedLootTables`.
- **Text that items share:** the item entry *Overdue Item* (`LG`) and the additional entries *Measuring Gear*
  (`XTH`).
- **Every other kind the importer reads:** spells, items, base items with their types, properties and masteries,
  magic variants, actions, conditions, diseases and statuses, rules, senses, skills, loot tables, traps, hazards,
  decks and cards, objects and vehicles. Each has an entry in both editions where the real archive does.

## Writing more

Write each new entry in the shape of a real 5etools entry of the same kind and edition: legacy entries use
`{@atk mw}` and lowercase damage types, modern ones use `{@atkr m}`, capitalised damage types and
`{@variantrule Advantage|XTH}`. Tags refer to this game's own sources (`{@spell eviction notice|TH}`,
`{@condition Served|XTH}`), never to real ones.

Condition tags such as `conditionInflict` only accept the standard conditions, so this game's own conditions are
written in the text and not tagged.

Check each file against the 5etools JSON schemas in the `schema/brew` folder of
[5etools-utils](https://github.com/TheGiddyLimit/5etools-utils) at version 0.17.44, the schema of 5etools 2.42.0.
The site schema lists only the real sources' item types, properties and storylines, so a made-up source can't pass
it. Python's `jsonschema` also rejects the `addSkills` mod of every real template, *Drow* included, so that error can
be ignored. Each new entry also goes in `search/index.json`, which `Catalog.preview` counts the content of each
source from.

## Art

Images are generated with ChatGPT. Start each prompt with the shared style line, and for a token add the token line.

> Hand-painted fantasy tabletop RPG art, warm muted colours, soft lighting, clean readable shapes, gently comic
> rather than grim. No text, lettering, logos or watermarks.

> A top-down token, seen from above at a slight angle, centred and filling almost the whole square, with a fully
> transparent background, no circle frame, no ground shadow. Square, 1024×1024.

Maps are asked for without a grid, and the grid is drawn afterwards by script so that it is exact. ChatGPT can't
draw a grid to the pixel.

ChatGPT's transparent backgrounds aren't clean, so each token is cleaned by script: alpha below 20 is haze and
becomes 0, and alpha of 250 or more becomes 255. The token is then cropped to its subject and fitted, centred, in a
1024×1024 square with a 20-pixel margin, and saved as WebP. ChatGPT draws the *Gelatinous Lodger* opaque, so its
jelly is lowered to alpha 160 by script, while the things inside it stay solid. The *Elf Conveyancer* keeps the
faint alpha of the magic around its deed. Titles on covers are lettered by script, because ChatGPT's lettering
can't be relied on: "LAIRS & LEASES" over the title in Liberation Serif Bold, dark on a pale sky and light on a
dark one, with a soft halo of the other colour.

### Prompts used so far

- **Map, the tax office** (`map-tax-office-32x18.png`, 1600×900 with 32×18 cells of 50 pixels): "A top-down battle
  map, viewed from directly above, of a cramped medieval-fantasy tax assessor's office on the ground floor of a
  rented tower. It has rows of wooden filing cabinets and overflowing in-trays, a counter with a brass bell, a
  waiting bench, a dripping ceiling leak over a bucket, a vault door, and a small courtyard with a well and a
  neglected garden. 16:9 landscape, filling the whole frame, no border, no grid lines, no perspective tilt."
- **Cover, *Tenant's Handbook*** (600×800): "A portrait book cover illustration for a fantasy RPG rulebook about
  property management. A party of adventurers, with a wizard holding a clipboard, a fighter carrying a blank wooden
  estate agent's signpost and a halfling with a ledger, stands in front of a crooked dungeon entrance fitted with a
  letterbox. Leave an empty band across the top third for a title. 3:4 portrait."
- **Covers** (600×800), each after the style line and "A portrait book cover illustration for a fantasy RPG about
  property management. Leave an empty band across the top third for a title. 3:4 portrait.":
  - *Monster Manifest (2014)*: "A floating sphere of debt with one huge eye and many small eyes on stalks, each
    wearing a monocle, looming over a desk buried in unpaid bills."
  - *Landlord's Guide (2014)*: "A vampire landlord in a velvet coat on the doorstep of a crumbling castle, holding an
    enormous ring of keys and waiting to be invited in."
  - *Tenant's Handbook (2024)*: "An elf wizard, a dwarf surveyor and a halfling bookkeeper proudly carrying furniture
    up the steps of a freshly painted dungeon at sunrise."
  - *Landlord's Guide (2024)*: "A robed landlord seen from behind, leaning over a table-sized model of a dungeon with
    tiny furnished rooms, placing a tiny door."
  - *Monster Manifest (2025)*: "A queue of monsters in a waiting room: an owlbear in a dressing gown, a green
    gelatinous cube, a small kobold with a spanner and a huge red dragon squeezed in at the back."
  - *Everrent: Rising from the Last Audit*: "A towering magical city of stacked apartments, with brass lifts and
    airships trailing paperwork, and a tiny grinning winged imp with an abacus in the foreground."
  - *Curse of Strata*: "A gloomy gothic apartment block in the mist, with one lit window and a pale vampire baron
    looking out, while a small party of adventurers hesitates at the intercom." The rooftops rise into the top
    third, so its title is one line set higher.
- **Tokens** (`token-<name>-1024`), each after the style and token lines:
  - *Owlbear Sublet*: "An owlbear lodger: a large owl-headed bear wearing a threadbare dressing gown and clutching a
    rent book, looking grumpy."
  - *Lich Assessor*: "A skeletal lich in the robes of a tax assessor, with a green ledger glowing in one hand, a
    quill in the other and half-moon spectacles on its skull."
  - *Goblin Bailiff*: "A small goblin bailiff in an oversized peaked cap and tabard, holding a rolled-up notice and a
    short club, looking officious."
  - *Goblin Bailiff Boss* (its prompt was lost, and this describes the art): "An older goblin bailiff in a flat
    cap and a long coat with brass buttons, holding a large ring of keys in one hand and an armful of sealed notices
    in the other, looking unimpressed."
  - *Gelatinous Lodger*: "A translucent green gelatinous cube with a key, a teacup, an umbrella and an unpaid bill
    suspended inside it. Its edges are soft and glossy and slightly see-through." It is partly transparent on
    purpose, to test outlines and shadows of an image with transparency inside it.
  - *Imp Auditor*: "A tiny winged imp wearing a green eyeshade visor and sleeve garters, carrying an abacus,
    grinning."
  - *Adult Red Tape Dragon*: "A large red dragon tangled in red ribbon, curled possessively around a hoard of files
    and rubber stamps."
  - *Beholden*: "A floating sphere with one huge eye, a toothy frown and many eye stalks, each holding an unpaid bill."
  - *Taxrasque*: "A colossal spiked, horned reptilian monster with a calendar page stuck on one horn, biting a neat
    slice out of a tower."
  - *Vampire Landlord*: "A pale vampire in a velvet coat and cravat, holding a ring of keys and a rent demand."
  - *Concierge*: "A dignified concierge in a brass-buttoned uniform, carrying a tall stack of parcels and a bell."
  - *Kobold Caretaker*: "A small kobold in overalls with a tool belt, hugging a huge spanner and beaming with pride."
  - *Squatter*: "A cheerful ragged adventurer wrapped in a blanket, holding a cooking pot and a crowbar."
  - *Swarm of Silverfish*: "A dense swarm of tiny silvery insects carrying scraps of chewed paperwork."
  - *Wolf at the Door*: "A lean grey wolf in a bow tie, standing on a doormat with a final demand in its jaws."
  - *Dwarf Surveyor*: "A stout dwarf fighter in chainmail with a surveyor's measuring staff slung across a shield,
    standing ready."
  - *Elf Conveyancer*, which is also the token of the *Conveyancer*: "An elf wizard in a neat waistcoat and
    robes, holding a wax-sealed deed that is crackling with magic."
  - *Halfling Bookkeeper*: "A halfling rogue in a dark cloak with a ledger under one arm and a dagger in the other
    hand, peering over tiny spectacles."
