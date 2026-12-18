# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Material Plane is an in-person Virtual Table Top (VTT) and encounter tracker for D&D 5th edition (2024). It's a macOS application (macOS 27+) written in Swift 6.3.

## Build and Test Commands

```bash
# Build main app (Xcode project)
xcodebuild -project MaterialPlane.xcodeproj -scheme MaterialPlane build

# Run main app tests
xcodebuild -project MaterialPlane.xcodeproj -scheme MaterialPlane test

# Build FifthEdition package
swift build --package-path FifthEdition

# Test FifthEdition package
swift test --package-path FifthEdition

# Format code (enforced in CI)
swiftformat .

# Lint without changes
swiftformat --lint .
```

## Architecture

The app uses a hybrid architecture combining SwiftUI, AppKit, and SpriteKit:

### Three-Layer Pattern

1. **Model Layer**: `Dungeon` is the `@Observable` single source of truth containing Maps, Tokens, Encounters, and Effects
2. **Scene Layer**: `DungeonScene` (SpriteKit) renders the model for either DM or Player views
3. **View Layer**: `DungeonView` (SwiftUI) bridges to `DungeonSceneView` (AppKit) via a Coordinator

### Event Flow

Events flow: SwiftUI → AppKit (`DungeonSceneView`) → Tool → SpriteKit (`DungeonScene`) → Model updates → SwiftUI observes changes → Scene updates

Tools (Select, Hand, Grid, Effect, Room) are NSResponder-based classes that receive events from `DungeonSceneView` and manipulate both the scene (for 60fps preview) and the model (for persistence).

### Key Components

- **MaterialPlane/**: Main app source
  - `Model/`: Dungeon, Token, Map, Camera, Effect, Tool enum
  - `Scene/`: DungeonScene, DungeonSceneView, node types (TokenNode, MapNode, etc.), tools
  - `View/`: SwiftUI views (DungeonMasterView, PlayerView, DungeonView)

- **FifthEdition/**: Swift Package for 5eTools data parsing
  - Parses creature bestiary data from 5eTools JSON format
  - Uses SwiftData for indexing imported data
  - Use public API from this package in code and tests as if it were part of the main app.

### File Format

Dungeons are saved as `.dungeon` packages (directories) containing JSON metadata plus embedded map/token image assets.

### Documents and Assets

`Dungeon` conforms to the SwiftUI `Document` protocol (`Model/Dungeon+Document.swift`), reading and writing by URL.
It is its own `DocumentReader` and `DocumentWriter`, and `Dungeon.Snapshot` is the one value type passed both ways.

- Maps and tokens hold an `Asset`, which refers to exactly one file: `.filename` for a file in the package's `Assets`
  directory, or `.url` for a file anywhere else. Never store a URL inside the package; use `Dungeon.resolve(_:)` each
  time a file is needed, which returns a `.url` asset or `nil` if the file is missing.
- Imported and pasted files are copied into `AssetStage`, an app-wide temporary directory, which keeps a record of
  what it has copied so that the same file is only staged once. Staging drops any number from the name of the file.
  Creature tokens are used in place from Application Support.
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

## Code Style

SwiftFormat is enforced via GitHub Actions. Key rules:
- 4-space indentation
- 120 character max line width
- Type/function attributes on previous line
- Prefer Swift Testing over XCTest (`--enable preferSwiftTesting`)

- Never workaround concurrency issues using `nonisolated(unsafe)`.
- Never workaround concurrency issues by adding `@preconcurrency` or `MainActor.assumeIsolated` since those nearly always just move a compile-time error to a runtime assertion.

## Dependencies

- **ZIPFoundation**: Archive handling for 5eTools data
- **OrderedCollections**: Ordered dictionary types
- **MemberwiseInit**: Macro for memberwise initializers
