# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code), and other agents, when working on Material Plane. It
collects what Scotty (GitHub `keybuk`, the author and only reviewer) has asked for in earlier reviews, so read all of it
before writing code or opening a pull request. Rules marked with an example came from a specific review; follow the rule,
not just the example.

When a rule here disagrees with what Scotty says in a review or a conversation, he wins; update this file in the same
PR or a follow-up so it stays true.

## The project

Material Plane is an in-person Virtual Table Top (VTT) and encounter tracker for D&D 5th edition (2024). It runs on
a Mac with the Player View on an external 4K display laid on the table, where small rendering imperfections are
visible. It's a macOS application (macOS 27+) written in Swift 6.3, in the Swift 6 language mode at project level.

5etools data is parsed by Scotty's own FifthEdition package (<https://github.com/keybuk/FifthEdition>, checked out
beside this repository on his Mac at `~/Developer/FifthEdition`), a remote package dependency of the Xcode project.
Material Plane follows the same formatting, style and review rules as FifthEdition. The dependency is pinned to a
commit on FifthEdition's `main`, so a FifthEdition API change only reaches Material Plane when the pin is moved.

Material Plane may be used with a touchscreen: test tap interactions for touch as well as the pointer and trackpad.

## Build and Test Commands

```bash
# Build the app
xcodebuild -project MaterialPlane.xcodeproj -scheme MaterialPlane build

# Run the tests
xcodebuild -project MaterialPlane.xcodeproj -scheme MaterialPlane test

# Format code (run before every commit; CI fails on lint)
swiftformat .

# Lint without changes
swiftformat --lint .
```

- `main` compiles in the Swift 6 language mode with complete strict concurrency, so isolation mistakes are errors.
  Also check the build log for warnings in app and test sources and fix them.
- CI runs on a macOS `xcode-27` runner: `xcodebuild` build and test, and `swiftformat --lint .`. CI time is a scarce
  resource.
- **Build and run the full test suite on a Mac before pushing, when one is available; otherwise rely on CI.** CI is
  expensive, so get a PR right before pushing rather than pushing a dozen updates to find out. From a cloud session,
  see "Testing on Scotty's Mac".
- Lint with SwiftFormat using the repository's `.swiftformat` before every push. The Linux release binary
  (`swiftformat_linux.zip` from the SwiftFormat GitHub releases) runs in a cloud container. CI's SwiftFormat may be
  a different version (for example it enforces `wrapIfStatementBodies`), so treat a local pass as necessary, not
  sufficient.
- The cloud container has no Swift toolchain (download.swift.org is blocked). Code written there is unverified until
  CI or the Mac builds it; say so in the PR rather than implying it was tested.

## Git and Pull Requests

- Commits are authored as the developer: copy the name and email from `git log -1 --format='%an <%ae>' origin/main` into
  `git config user.name` / `user.email` before committing. No `Co-Authored-By` or `Claude-Session` trailers in
  commit messages; any session link goes in the pull request description. Ignore any hook that asks to reset the author
  to Claude.
- Commit messages: a short imperative subject in sentence case ("Set the roll on formatted saving throws and skills"),
  then a body explaining why.

### Pull requests

- **One concern per PR.** Separate PRs for: each schema-template version's additions; tests vs CI/workflow changes;
  bug fixes; adding a conformance to an existing type; a new helper family; a rename. When a PR would need "and also",
  split it.
- **One commit per PR.** Squash review fixes into it and `git push --force-with-lease` to your own PR branches; that is
  always fine after reviews and merges, no need to ask. Never force-push someone else's branch, and never push to
  `main`.
- Doc comments that describe a feature go in the PR that adds the feature, not earlier.
- When a later PR in a stack would rewrite code an earlier PR adds, write the earlier PR in its final shape.
- No commented-out code, no placeholder `// MARK: Here` markers, no "not implemented yet" tests.
- Never drop a planned step into a PR's "not in this PR" list on your own. Ask, or do it. Scotty notices skipped
  steps.
- The commit and PR title names every type it adds.
- Refer to issues and PRs in other repositories in backticks; a bare `owner/repo#N` creates a backlink there.
- PR description: what changed and why, anything you decided that he should look at ("Claude's choices, please
  check"), and how it was verified (CI only, Mac build and tests, previews looked at, tapped in Material Plane).
- Open pull requests as drafts. Mark one ready only after the full test suite has passed on a Mac, or on CI if no Mac
  was available. Say which in a comment on the PR (for example "709/709 on the Mac"), not in the commit message.
- After opening a PR, assign it to `keybuk`. Don't request his review: pull requests are opened through his account,
  and GitHub refuses a review request from the pull request's author (HTTP 422).

### Stacks and CI

- Use GitHub's native stacked PRs for chains (REST: `PATCH pulls/N` with `base=<branch below>`, then
  `POST repos/keybuk/MaterialPlane/stacks` with `{"pull_requests": [bottom, …, top]}`).
- A stacked pull request can't change its base. To insert one, `POST stacks/{n}/unstack`, PATCH the
  bases, then `POST stacks` with the new order (`stacks/{n}/add` only appends). Pushing a head that its base
  already contains closes the pull request, so PATCH bases before pushing. Once the head differs from its base again,
  `PATCH pulls/N` with `state=open` reopens it. A closed pull request whose base branch was deleted can't be reopened;
  open a new one.
- CI runs on PRs based on `main` or in a stack.
- Keep stacks short and move slowly: never pile up many pending PRs in one stack. Every fix low in a stack reruns CI for
  every PR above it.
- Scotty reviews a stack one PR at a time, walking up it. Rebasing the PRs above while he reviews creates churn, so
  after a review fix push only the PR under review, and leave the branches above it alone. Rebase each one only after
  the PR beneath it has been approved and merged.
- After a merge, GitHub may or may not restack the branches above by itself. Fetch, compare, and reset local branches
  to the remote before doing anything; its restack push does start CI, but the runs can take ten minutes to appear.
- Scotty merges by rebase (`PUT pulls/N/merge` with `merge_method=rebase` when he asks you to); the repository has no
  auto-merge. A pull request in a stack refuses that with HTTP 403: use `PUT pulls/N/merge-async` with
  `merge_method=rebase` and `sha=<head>`, which answers 202 and merges within a minute.

### Reviews

- Scotty reviews on GitHub with inline comments. Make the change, reply on each thread saying what you did, and resolve
  it. Replies fail with HTTP 422 while he has a pending draft review open: wait for him to submit, or answer in an
  issue comment on the PR and still resolve the thread.
- **Infer the consequences of a review comment.** If he asks to move a file into a folder, move the files that add
  extensions to it, and test files too. If he corrects a pattern in one place, fix every other place it appears in the
  PR and in the rest of the stack.
- Ask before deleting code he wrote that a review didn't explicitly remove.
- Apply a rule from one review to all open and future PRs.
- Scotty sometimes force-pushes `main` or his own changes to a PR branch, and merging the bottom of a stack rebases the
  pull requests above it: fetch before rebasing or pushing, and never force-push over his commits. If he pushes a
  commit onto your branch, add yours on top and leave the squash to him unless he asks.
- When a later message changes the answer to an earlier review comment, the later one wins; don't keep both shapes.

### Testing on Scotty's Mac

From a cloud session, start a Remote Control session on Scotty's Mac with the folder `/Users/scott/Developer`.

- Work in a fresh clone or worktree under `~/Developer/.claude-scratch/`, never in his own `~/Developer/MaterialPlane`
  checkout: it often has uncommitted work and a local FifthEdition reference, and may not compile.
- Macro validation fails unless `Package.resolved` pins revisions Scotty has already trusted in Xcode, so match his
  checkout's pins, or pass `-skipMacroValidation` to `xcodebuild` as CI does.
- The Xcode tools work too: `XcodeOpenWorkspace`, `BuildProject`, `RunAllTests` (about a minute), `RunSomeTests`,
  `RenderPreview`. If the scheme flips to a package scheme after files change, `XcodeSwitchScheme` to
  `MaterialPlane`. To time code in the app, a scratch test can report durations with `Issue.record`.
- Xcode's `RunCodeSnippet` and `RenderPreview` act on whatever workspace Scotty has open, so open the scratch clone
  first.
- To A/B a preview timeout, close and reopen the workspace before each `RenderPreview`; only a fresh launch times out.
- To exercise the running app, use `RunProject` and computer use on `com.netsplit.MaterialPlaneDebug` (sandboxed:
  save sheets refuse cmd-shift-G and dot-folders). First check `computer_list_apps` for a second debug instance;
  if Scotty has one running, stay off his screen.

## Architecture

The app is a hybrid of SwiftUI, AppKit and SpriteKit, and of SwiftData and Codable. `HACKING.md` describes the
model and the event flow in more detail; keep it in step with this section.

### Three-Layer Pattern

1. **Model Layer**: `Dungeon` is the `@Observable` single source of truth containing maps, tokens, cameras, the
   selection and the undo manager. It is split into topic extensions (`Dungeon+Maps.swift`, `Dungeon+Tokens.swift`,
   `Dungeon+Cameras.swift`, `Dungeon+Document.swift`, ...).
2. **Scene Layer**: `DungeonScene` (SpriteKit) renders the model for either the Dungeon Master or the Player view.
3. **View Layer**: `DungeonView` (SwiftUI) hosts `DungeonSceneView` (AppKit) via a Coordinator.
   `DungeonMasterView` and `PlayerView` host `DungeonView` and the rest of the UI.

### Event Flow

SwiftUI → AppKit (`DungeonSceneView`) → SpriteKit (`DungeonScene`) → model updates → SwiftUI observes changes →
view updates.

The selected tool lives in `Editor` (`Model/State/Editor.swift`), a SwiftUI state value bound into `DungeonView`.
`DungeonSceneView` receives events and moves scene nodes directly for 60 fps feedback (SwiftUI rate-limits view
updates), then commits the final change to the model.

### Key Components

- **MaterialPlane/**: the app
  - `Model/`:
    - `Dungeon/`: `Dungeon` and its extensions, `Map`, `Token`, `Camera`, `Effect`.
    - `Asset/`: `Asset`, `Quartermaster`, and the assets of a `Dungeon` (`Dungeon+Assets.swift`).
    - `Library/`: the content the user imports, which the Library window (`LibraryView`) shows.
      - `Origin/`: where 5etools and Homebrew content is read from, with the version it holds once read (`Origin`;
        the same place at another version is found with `isSamePlace(as:)`, not `==`), and the `Cache` of its files.
        `ContentLoader` loads the files of each FifthEdition container, with those holding the lore about its
        content, giving its content the edition of its source and resolving the copies in those that may hold them.
        `GitHub/`: the releases of a GitHub repository.
      - `Catalog/`: the `Catalog` of each `Source` an origin offers, built from its indexes, with the edition each is
        for.
      - `Import/`: a `Manifest` lists the sources one batch imports, with the sources they require, and `Importer`
        runs it: it stages each source with the content of its containers and the maps in the text of its books and
        adventures through `Librarian`, and commits the batch or discards it. `ImportProgress` holds the batches
        being imported and those that failed, which the Library window shows in a bar along its bottom
        (`ImportBar`).
      - `Store/`: the store of imported FifthEdition data, `OriginIndex`, `SourceIndex`, `EntityIndex` and
        `MapIndex`, written only by `Librarian`. `Curator` keeps the artwork of imported sources, such as tokens and
        covers, staging the files of a batch until it commits. Each source records the paths of its artwork, and
        `Librarian` removes a source with the sources that require it, the sources imported only because it required
        them, and the artwork that no other source has. The Library window checks each catalog for a newer version
        when it becomes the window in use (`Origin.check`), and a source whose catalog has an update of it
        (`SourceIndex.hasUpdate(in:update:)`) is updated from its cover.
    - `State/`: SwiftUI state (`Editor`, `Session`).
  - `Scene/`: `DungeonScene`, `DungeonSceneView`, nodes (`MapNode`, `TokenNode`, `GridNode`, ...); `Debug/` nodes.
  - `Views/`: SwiftUI views, with `Commands/` (menu commands) and `Toolbars/`.
  - `Utilities/`: extensions of library types, one `Type+Feature.swift` file each.
  - `Preview Content/`: a made-up 5etools archive for Previews and tests (see below).
- **MaterialPlaneTests/**: Swift Testing tests, `Resources/` and `Snapshots/<TestFile>/` PNGs.

Use FifthEdition's public API in code and tests as if it were part of the app.

### File Format

Dungeons are saved as `.dungeon` packages (directories): `Dungeon.json`, `Maps.json`, `Tokens.json`, `Cameras.json`
and an `Assets` directory of map and token files. When the format changes, read the old format and always write the
new one; format changes go in their own pull request ahead of the code that needs them.

### Documents and Assets

`Dungeon` conforms to the SwiftUI `Document` protocol (`Model/Dungeon/Dungeon+Document.swift`), reading and writing
by URL. It is its own `DocumentReader` and `DocumentWriter`, and `Dungeon.Snapshot` is the one value type passed both
ways.

- Maps and tokens hold an `Asset`, which refers to exactly one file: `.filename` for a file in the package's `Assets`
  directory, or `.url` for a file anywhere else. Never store a URL inside the package; use `Dungeon.resolve(_:)` each
  time a file is needed, which returns a `.url` asset or `nil` if the file is missing.
- Imported and pasted files are staged by `Quartermaster` in an app-wide temporary directory. Each staging makes a
  copy of its own, even of a file staged before, so each map or token added gets an asset of its own. Staging drops
  any number from the name of the file.
  A creature's token is staged from the artwork `Curator` keeps when the creature is added to a dungeon, so the
  dungeon keeps it once the source is removed.
- Files keep the names of their originals. When saved, a file whose name is already used by a different file is
  staged again under a numbered name ("Goblin.webp", "Goblin~2.webp"). A file in a saved document is never renamed, so
  it keeps its number even once it no longer needs it. Equal assets are the same file and share a filename; files
  are never compared by content.
- SwiftUI gives the writer a new temporary directory for every save and autosave, so `Dungeon.Snapshot.write(to:)` always
  produces the complete package. A snapshot of a dungeon holds only `.filename` assets, and the URL to copy each from.
- SwiftUI doesn't say when a save has finished. The writer calls `Dungeon.didWrite(assetURLs:)` after a successful
  write, and `adoptWrittenAssets()` turns those `.url` assets into `.filename` assets once their files can be found
  in the document, at the latest before the next save.
- `apply(snapshot:previous:)` is also called on an open dungeon when a version is restored, so it replaces everything.
- A `.filename` asset that's removed is staged first so it no longer depends on the package. That keeps undo working
  after the document has been saved without it.
- Packages saved before `Assets` hold map files in `Maps` and token files in `Tokens`. They are still read, with
  their files staged when opened, and are saved in the new layout.

Design rulings behind this, which also apply to new code:

- An asset is just an asset: nothing in `Asset`, `Quartermaster` or `resolve` knows about maps or tokens; only the
  struct holding the asset does.
- A helper type does its own housekeeping (`Quartermaster` removes its own stage directories); callers never pass dictionaries
  around to track what it did. Duplicated code at the call sites is the sign of this mistake.
- A file in a saved document keeps its name, because renaming churns cloud sync. Files are never compared by
  content (too costly for video), and no source paths are stored in a document (they would leak paths from one
  person's computer). Adding the same creature twice gives two files; that is accepted.
- Don't hold a lock across an expensive copy: `Quartermaster` is `@MainActor`, with only `root` and
  `removeDirectory()` `nonisolated`. Removing stale staged files must never block launch.
- SwiftUI's `Document` tracks unsaved changes only through undo registration, and there is no save action in the
  environment.
- The default token image is an app bundle resource used by URL, never staged.
- Never read map or token files into memory to hold them: images become GPU textures and videos are played by
  AVFoundation, which both want a URL. That is why assets are URLs rather than `FileWrapper`s.
- Old packages saved by `FileWrapper` hold names like `1__#$!@%!#__Goblin.webp`, one copy per token. Opening one drops
  that prefix so each file gets its original name back; the copies are not merged, and save as `Goblin~2.webp` and so
  on.

### Model Rules

- `Dungeon` model properties come first, in logical order rather than alphabetical (`gridSize`, `cameras`, `maps`,
  `tokens`, `selection`). The `@ObservationIgnored` properties follow in alphabetical order (`configuration`,
  `modelContainer`, `readSourceURL`, `undoManager`, `writtenAssetURLs`). `Dungeon.Snapshot` follows the same order.
- `Camera`, `Map` and `Token` also keep their stored properties in logical order, the order of their file
  format, rather than alphabetical.
- No side "state" type outside the formal `Dungeon` model, and no two structs holding the same data.
- An empty struct that only conforms to a protocol is a smell: put the conformance on a real type.
- Collection-like properties are plural (`dungeon.maps`, `dungeon.tokens`, `dungeon.cameras`), even where the JSON
  key stays singular for compatibility.
- The Player View has its own Control-modified menu commands; the plain View menu camera commands act on the Dungeon
  Master camera only.

### 5eTools Data

- SwiftData stores imported data (`SourceIndex`, `EntityIndex`); complex schema is stored as encoded `Data` with
  the indexable keys copied into the model.
- `SourceIndex` records the format its content was imported in. Increase `SourceIndex.currentFormat` whenever a
  FifthEdition update changes how content is encoded so that older data can't be read; older content then doesn't
  count as imported, and its source is offered again as an update.
- The creature list shows the creatures of the Library (`EntityIndex`), and a dungeon whose creatures can't be
  decoded has each replaced, while it is read, by the creature of the Library with the same name and source. If the
  source isn't imported in the current format, opening fails naming the source to import; if the creature is missing
  from it, opening fails naming the creature. The document isn't marked as edited, so the new creatures are saved
  with its next edit. The reader gets the Library's `ModelContainer` passed in, not through a shared global.
- Renaming a SwiftData model makes SwiftData drop its rows without an error, unless a migration plan carries them
  over. Adding a model, or a property with a default, to an existing store is safe.
- Previews and tests use *Lairs & Leases*, a made-up game: `MaterialPlane/Preview Content/5etools.bundle` is a
  small 5etools archive of its own books, in the archive layout and following the 5etools schema. Content the tests
  make up for themselves comes from the same game. `Preview Content/Lairs and Leases.md` describes the game, the case
  each entry shows, and the prompts for its art; follow it to add more. Never copy real book text into it. Use
  `Catalog.preview`, `Creature.preview(_:source:)`, `Creature.previews`, `Bestiary.previews`,
  `Spell.preview(_:source:)`, `Spell.previews`, `Spells.previews` and the `.library` preview trait.
- Previews get an in-memory `ModelContainer` (`XCODE_RUNNING_FOR_PREVIEWS=1`); opening the on-disk store in the
  preview process makes previews time out.
- Map test resources are named with a cell count (`map-tax-office-32x18.png`). That is only a test convention:
  code must never infer anything from a user's filename.

### Planned Direction

Keep new code compatible with these plans, which Scotty has decided but not yet built:

- A Metal renderer for maps, vision and fog of war, with SpriteKit kept for tokens and UI. The grid is drawn by a
  Metal shader and is unaffected by vision. Vision and fog textures must be full resolution for the 4K table display.
- Vision: walls are mandatory, each room has its own ambient light (bright, dim or darkness), bright light renders in
  full color, dim light in greyscale, and previously revealed areas as black-and-white outlines.
- The Player View becomes an `NSWindow` instead of a `WindowGroup`; `Session` and the `Cameras[role]` subscript are
  revisited then.
- Grid detection on map load (including the first frame of a video) is tested against every map in
  `~/Developer/MaterialPlane Assets/Maps` and `~/Developer/5etools-img/adventure`, not just the test resources.
  Refine at the artwork's full resolution, not only a downscaled copy. Keep detector code broken into commented,
  well-named steps.
- Painting vision masks on the CPU and uploading textures every frame was tried and is far too slow; vision belongs
  on the GPU.
- Spikes and experiments go on a branch or a separate copy, never in the main working tree.

## Swift code style

`main` is the style reference; when unsure, find the nearest existing example and copy it.

SwiftFormat is enforced via GitHub Actions; `.swiftformat` is the authority. Key settings: language mode 6, 4-space
indentation, `#if` not indented, 120 character max width, imports grouped by access control then alphabetical with
`@testable` last, `a..<b` without spaces, no partial argument wrapping (all arguments on one line or one per line).
`wrapIfExpressionBodies` is disabled on purpose: short `if`/`switch` expressions stay on one line
(`if x { .a } else { .b }`).

### Files

- New files start with the standard Xcode header naming Scotty:

  ```swift
  //
  //  Dungeon+Maps.swift
  //  MaterialPlane
  //
  //  Created by Scott James Remnant on 12/18/26.
  //
  ```
- New files are created by Scott James Remnant, dated `M/D/YY`, never by Claude.

- One top-level type per file, named for it. Four exceptions may share a file: data types with little code of their
  own beyond initializers, standard conformances and helpers about their own data; a format style's `String` and
  attributed versions; types that are read together; and a private helper type used only by its file, which stays
  private there.
- The file that declares a protocol may also hold the empty conformances of other types to it
  (`Dictionary+Updatable.swift`), rather than a two-line file for each.
- A file that extends a type is `Type+Feature.swift`, including nested
  types, conformances and Foundation types (`Dungeon+Maps.swift`, `Map+Codable.swift`, `CGRect+Insets.swift`). Tests
  are `<source file>Tests.swift`, one test file for each source file.
- File basenames must be unique in a target (duplicates break the build with "Multiple commands produce …"). Check
  with `git ls-files | xargs -n1 basename | sort | uniq -d`. Fix a clash with the `Type+` form; never invent a name
  like `SkillDefinitions.swift`.
- A nested type the parent's file doesn't use goes in its own file.
- A new helper family gets its own source file and its own test file, not a section of a shared file.
- When a file grows large, split it one type or concern per file (`Model/Dungeon/Dungeon.swift`,
  `Model/Dungeon/Dungeon+Maps.swift`).

### Declarations and ordering

- A conformance the compiler or a macro synthesizes (`Equatable`, `Hashable`, `Sendable`, `Codable`, `CaseIterable`) is
  listed with the type. A conformance the type implements goes in its own extension, even for a small enum, bigger
  ones in their own `Type+Protocol.swift` file, and so does every conformance to one of the project's own protocols,
  even an empty one. Nested types go in their own extension of the parent, one extension per nested type.
- Extension order: Swift protocol conformances, then the project's own protocols, then other extensions. Helper
  extensions on other types come after the main type's extensions, or go in their own files.
- Within a type: static members and nested types, then properties, then initializers; otherwise alphabetical (enum
  cases, constants, stored properties, attribute keys, private functions). In an enum, `special` goes last. This applies
  to constants and properties shared by several functions or other types; a constant, or even a property, used by a
  single function may instead go immediately before that function, and one used only by the functions of a `// MARK`
  section may go at the top of that section.
- Memberwise initializer arguments follow property order, so reordering properties changes call sites and tests.
- Paired members live together (`init(string:)` and `var string` in one extension).
- Helper types (such as `Dice.Term`) and complete sets of case tests (`isDice`, `isFixed`, …) go in their own
  extensions after the standard conformances.
- Enum cases are alphabetical unless the order means something, such as precedence
  (`add, subtract, multiply, divide`); then say why.
- No caseless enums as namespaces: make the members top-level types (`MarkupReference`, not `Markup.Reference`).
- Plain public structs use `@MemberwiseInit(.public, optionalsDefaultNil: true)`, not hand-written initializers (but not
  for an `OptionSet`). A hand-written initializer that gives the call site a different shape is fine.
- Every type is `Sendable` unless it explicitly needn't be. Every public value type that holds data is also
  `Equatable, Hashable` from the start; types that only do work, such as a parser, needn't be (SwiftUI helper types
  are exempt).
- Members are `private` unless another type needs them, then `fileprivate` when that type is in the same file
  (SwiftFormat's `redundantFileprivate` requires `private` at file scope). Be consistent within a file.
- Don't add conformances or API to library types only for tests (such as `CaseIterable` on `CodingKeys`); keep test
  helpers in the test target.
- Type-specific private helpers are private extensions on that type in the file.
- Helpers about a domain type belong with that type (ability abbreviations with `Ability`), not in the code that uses
  them. Behaviour always true of a model type belongs on the model, public and tested. A nested type belongs under the
  type it describes (`SpellSchool.Subschool`, not `Spell.Subschool`).
- Delete helpers nothing uses any more. Reuse an existing type (`Entity` for kinds of content) rather than adding a
  parallel enum.
- Don't add a second property that holds the same fact as another.
- Prefer member functions to `static` helpers, only use local closures if captured state is mutated, otherwise pass
  arguments to member functions. Shared app-wide values, such as the app's `ModelContainer`, are `private static let`.
- Mark an API whose obvious spelling silently does the wrong thing as a foot-gun and remove that path.

### Control flow and idioms

- Short `if`/`switch` expressions stay on one line (`if x { .a } else { .b }`); `wrapIfExpressionBodies` is disabled
  for that reason.
- Prefer `reduce` (including `(0..<n).reduce`) to a `var` accumulator in a `for` loop, unless it makes the code harder
  to read.
- Inline small one-off helpers into their caller, and a helper used at two sites into both. Too many small functions
  make code hard to read: a `switch` over a tuple is often clearer.
- Unwrap an optional once: `if let x { … } else { … }`, not `x ?? "—"` plus a separate nil check.
- Prefer to not use `map` on optionals (`dungeon.map { Bindable($0) }`) unless truly necessary or it truly improves
  readability; use `if let`, or `guard let` when `nil` is an error.
- Shadow a name rather than invent a new one (`var speeds = value.speeds`). Don't name a variable after a type that
  exists (`term` when there is a `Term`).
- Name a function for everything it can return, not its commonest case, and avoid names one letter-run away from a
  standard library name (`maximum` beside `max`).
- Prefer a real operator to a helper (`static prefix func -` rather than `negated`), and pass an initializer reference
  to `map`/`flatMap` (`flatMap(Die.init(sides:))`) rather than a closure.
- Prefer `Set<T>` to `[T]` when the order can be recomputed from the element's sort order: make the element
  `Comparable` and sort when encoding or formatting. Keep arrays where the author's order carries meaning and can't be
  recomputed (entries, prose lists, table columns).
- `Comparable` orderings must make sense to a reader, not just be total, and never order by `description`.
- Trailing commas in multi-line argument and collection lists.
- Prefer the Swift System module (`FilePath(url)?.stat()`) to FileManager attribute dictionaries.
- Naming: the app-wide instance is `shared`; actions are verbs (`stage`, not `parked`); focused values are named for
  what they hold (`dungeonMasterCamera`); avoid "Real" (`DataTests`, not `RealDataTests`); never shadow Swift or SwiftUI
  types (`Range`, `List`). An enum decoded from a JSON `type` key is `XType` with a property named `type`.
- Equality or hashing that deliberately departs from the obvious (such as ignoring case) carries a comment saying so.
- No force unwraps on data. An unwrap that can't fail by construction is fine, such as looking up a case in its own
  `allCases` in a `Comparable` conformance. Mark unfinished work `// TODO:`. `FIXME` is Scotty's own marker: never
  write one, and remove one only when he asks.
- Comments explain why, not what; don't narrate the logic or document the obvious. A blank line and a short `//` comment
  go before each logical block of a longer function, with no blank line between a comment and its code.
- Environment variables are prefixed with the project name (`FIFTHEDITION_DATA`) and defined as a named constant.

### Codable

- Hand-written coding keys, `init(from:)` and `encode(to:)` follow the order of the format's properties.
- No coding path may use `description`, `formatted(...)`, an unpinned `NumberFormatter`, or `localized*` string
  methods. Give the type an internal locale-independent `string` paired with `init(string:)`; `description` may follow
  the locale but coding never uses it, directly or via interpolation.
- Collections are non-optional with empty defaults (decoded with `?? []`), not optionals.
- No `Codable` conformance unless something actually encodes or decodes the type.
- Gotchas: Foundation provides configuration coding only for `Optional` and `Array`; a protocol refining another must
  redeclare its associated type; a dictionary key type needs `Codable` as well as `CodingKeyRepresentable` to decode
  `[Key: Value]`; synthesized `Codable` can't be added from another file.

### Documentation

- Every type, property, function, initializer, subscript, enum case and option gets a `///` doc comment (one line is
  fine), internal and private ones too, including literal initializers ("Initialize ``case(_:)`` from a string
  literal."). Functions document parameters, return value and thrown errors.
- Exempt: `Codable`, `Comparable`, and other Swift and Foundation protocol requirements, `CodingKeys` and their cases,
  and attribute scope key enums.
- A blank line before every doc comment.
- When you do document a protocol requirement, copy the protocol's own wording ("Formats a value, using this style.").
- Name the thing, then link the type: "a ``Dice`` formula", not "a ``Dice``".
- Keep the humor in existing doc comments, and a light touch is welcome in new ones ("A twelve-sided die.").
- Prefer `Self` in docs, tests and examples, unless the point is that the type can be named.
- Comments, including `// TODO:`, are sentences and end with a period. `// MARK:` lines are not. Keep bare
  `// MARK: -` lines: they place divider lines.

### Localization

- Every user-visible string is localized (`String(localized:)`, `AttributedString(localized:)`, `Text(…)`, with a
  `locale` carried through where text is generated).
- Each catalog entry gets an accurate hand-written `comment`; no `isCommentAutoGenerated`.
- Keep preview text out of the catalog: `Text(verbatim:)`, or interpolate a `String` variable with the comment
  `// Prevent preview text from appearing in string catalog.`
- Use Foundation format styles instead of hand-built text: `.number.sign(strategy: .always())` for signed modifiers,
  `NumberFormatter` `.ordinal` for ordinals, list format styles for "a or b".
- Separators ("; ", ", ") come from the catalog, and a line with several parts is one whole localized string.
- A noun that follows a number agrees with it by inflection (`"^[\(count) spell](inflect: true)"`), not by plural
  variations in the catalog. Only attributed text and `Text` apply it: `String(localized:)` leaves the markup in, so
  build an `AttributedString(localized:)` and take its characters.
- Lists of two formatted with `.or` have no comma; don't special-case it.
- `description` may follow the locale, so Codable and comparisons never use it (see Codable).

### SwiftUI

- Each view takes each model type directly through its own `init`; no ad hoc conversions in view files.
- `@State var x = otherProperty.y` isn't valid in a view or a `#Preview`; don't write it in doc examples either.
- Three or more views repeating the same modifier chain get a wrapper function.
- SwiftUI dynamic properties (`@State`, `@Environment`, ...) are `private` (SwiftFormat's
  `privateSwiftUIDynamicProperties`), so a view whose properties are set from outside has its own `init`.
- Inside a view: `@Environment` properties first, then shared `static let` constants, then stored properties, then
  `init`, `body`, and private functions in the order `body` uses them. A constant used by a single function goes right
  before that function.
- Views do layout only. When a view has to sort a list or build text inside a property, a format style or the model
  isn't doing enough.
- Specialized building blocks are top-level internal views, not nested types that shadow SwiftUI's `List`, `Table` or
  `Image`.
- A `ViewModifier` is named for its method: `onRoll` is `OnRollModifier` in `OnRoll.swift`. Sibling APIs added in
  different PRs match in form.
- Make a model type `Identifiable` in an extension rather than keeping a second piece of state for `popover(item:)`.
- In a file that also imports FifthEdition, environment and focused values use `@SwiftUI.Entry`, because a bare
  `@Entry` clashes with FifthEdition's `Entry` type.
- Previews exercise the standard initializer; never add an initializer or API to a view just for its `#Preview`. One
  preview per thing shown; combinations get their own named `#Preview("With References")`.
- Internal views require explicit parameters where relying on a default would be a mistake.

### Concurrency

- Never work around concurrency issues using `nonisolated(unsafe)`.
- Never work around concurrency issues by adding `@preconcurrency` or `MainActor.assumeIsolated`, since those nearly
  always just move a compile-time error to a runtime assertion.

## Tests

- Swift Testing only, no XCTest. Suites are `struct`s named `<Thing>Tests` in `<Type+Topic>Tests.swift`, one per area.
  Suites are sorted alphabetically within a file; the tests inside a suite keep the logical order they were written in.
- No helper enum when a suite can hold the shared statics.
- A local holding `formatter.format(x)` is named `formatted`; `description` is only for the `description` property.
- Test names are raw identifiers describing the behaviour, with `@Test` on its own line:
  ```swift
  @Test
  func `string is its text`() { ... }
  ```
- Use `#require` to unwrap (never `!` in tests), `#expect` to assert, and `@Test(arguments:)` for tables.
- Generic helpers get unit tests.
- Tests that need external data are gated on an environment variable and skip when the data is missing.
- Never force an implicitly unwrapped optional that tests commonly leave unset (`Map()` and `Token()` without an
  asset): a crash in one test fails every test running with it.
- Snapshot tests store PNGs in `MaterialPlaneTests/Snapshots/<TestFile>/`; renaming a test means renaming its PNG.
- Don't duplicate a long JSON fixture to test an alternate encoding: fix the input to the canonical form, or test
  the alternate form separately with a short fixture.

## FifthEdition

FifthEdition has its own `CLAUDE.md` (<https://github.com/keybuk/FifthEdition/blob/main/CLAUDE.md>), and any change
to it follows that file. Read it from FifthEdition's `main`, not a local working copy. Its "Swift code style" section
is the shared style for both code bases; when the two files disagree on shared style, bring this one into line.

## Working with Scotty

- **Slow down.** Scotty reviews one piece at a time. While a pull request is in review, act only on his comments on
  it: don't start later work, rebase the branches above it, or raise questions about later pull requests until it
  merges.
- **Scotty decides the API.** Scotty decides anything that changes the shape of the public API or the plan. Make
  reversible changes and say what you chose; ask before irreversible ones. Flag your own unconfirmed design choices in
  the PR description.
- **Recommend the best choice.** Give Scotty a plain recommendation with the requirement-level reasoning, not a menu of
  options.
- **Write and stick to the roadmap.** Keep a running list of follow-up work Scotty asks for in a roadmap artifact, and
  don't start roadmap items until he asks.
- **Small pull requests, small stacks.** One concern per pull request (for example one type, format style, view).
  Split early; "this PR is too large and needs to be broken up" is a review comment to avoid. Open only the one or two
  pull requests he is about to review, and keep later work on local or unpushed branches until the earlier ones merge.
- **Discuss design in text first** when he asks, and write no code until he agrees. Take his design as the basis,
  fill its gaps with concrete answers and a recommendation, and ask only what you can't decide. Don't count as gaps
  in his design things your own proposal also glossed over.
- **A question is a question.** "Why is this still needed?" asks for an answer, not a change: answer it and wait.
- **Infer the consequential changes.** When a comment asks to move or rename something, also move or rename the
  related files (format styles, Codable extensions, tests, snapshot PNGs) to match. "Always infer changes like that."
- **Keep diffs minimal.** He questions any unexplained change, such as an added `return` or a vague comment.
- **Never say something was agreed** unless he said so. Say which reading of an ambiguous request you chose.
- **Every question you ask on GitHub must also be in your summary to him in chat.** Outdated review threads collapse
  and the question gets lost.
- **Don't take the wheel without asking.** Scotty often has his own debug build of the app running while he reviews.
  Don't drive the app on his screen while it's in use.
- **Check your own scripted edits.** After a scripted replace across files, grep for what else it matched.
- **Track removed TODOs.** When you remove a `FIXME`/`TODO` block, tell Scotty and add its text to the roadmap.
- **Try things before you claim.** Never claim a language or framework limitation you haven't tried. Test it on a Mac
  or in CI before designing around it or telling Scotty.
