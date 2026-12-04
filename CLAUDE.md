# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Material Plane is an in-person Virtual Table Top (VTT) and encounter tracker for D&D 5th edition (2024). It's a macOS application (macOS 27+) written in Swift 6.2.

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

- Maps and tokens hold an `Asset`: the filename of their image or video in the package, plus a transient `source` URL
  for files not saved yet. Never store a URL inside the package; use `Dungeon.url(for:)` each time a file is needed.
- `Dungeon.url(for:)` prefers an asset's `source`, and only looks in the package by filename for assets without one.
- Files keep the names of their originals. Each save numbers different files that share a name ("Goblin.webp",
  "Goblin~2.webp"), working the numbering out again from scratch and updating the filename in each asset. Assets
  found at the same URL are the same file and share a filename.
- Imported and pasted files are copied into `AssetStaging`, an app-wide temporary directory. Creature tokens are used
  in place from Application Support.
- SwiftUI gives the writer a new temporary directory for every save and autosave, so `Dungeon.write(_:to:)` always
  produces the complete package, copying each asset from wherever it currently is.
- `apply(snapshot:previous:)` is also called on an open dungeon when a version is restored, so it replaces everything.
- An asset that's removed, or given a different filename by a save, is staged first so it no longer depends on the
  package. That keeps undo working, and keeps the asset findable if the save fails.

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
