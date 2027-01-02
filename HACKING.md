# Hacking

- Format files using <https://github.com/nicklockwood/SwiftFormat>
- If using Xcode, install the Source Editor Extension to add "Editor → SwiftFormat → Format File".

## Toolkits

- SwiftUI for UI code. This keeps things modern and cross-platform, and use Apple idioms and approaches where possible, rather than workarounds/hacks.

- SpriteKit for map drawing. This is a reasonable compromise, it's easier to work with than Core Graphics/Animation since it already creates primitives for layers, groups, items, etc. and much easier to work with than Metal.

- Use AppKit or UIKit where it makes sense. For example the SpriteKit view is hosted inside an AppKit/UIKit view rather than the SwiftUI SpriteView; because life is too short to handle complex events in SwiftUI.

- Use SwiftData for persistence of external data such as the 5etools import, and Campaign tracking since that's mostly just data linking. But store complex schema as encoded Data, with indexable/queryable keys copied into the Model.

- Dungeons are documents saved to the filesystem or iCloud, and are self-contained. You can mail one to a friend and they'll have everything, except it won't sync to the campaign (but would if you loaded it again).

## Model/View Patterns

The goals of the app, in particular the seperate Dungeon Master and Player scene renderings, lend very well towards Model/View separation. At the same time, SwiftUI really isn't suitable for the kind of complex event handling that we need, so the app is a hybrid of SwiftUI and AppKit, and for similar reasons, a hybrid of SwiftData and Codable.

- `Dungeon` (Swift) is the model, and where updates to maps, tokens, etc. are made.

- `DungeonScene` (SpriteKit) reflects this model, for either the Dungeon Master, or Players. Changes to the model update the scene on the display interval refresh.

- `DungeonSceneView` (AppKit) hosts the `DungeonScene` and acts as the controller for editing the `Dungeon` model.

- `DungeonView` (SwiftUI) hosts `DungeonSceneView`.

- `DungeonMasterView` (SwiftUI) hosts `DungeonSceneView` and the rest of the UI. Changes to the model are observed and update the views.

Example flow:

- `DungeonMasterView` (SwiftUI) has a toolbar button containing the Grid tool, bound to a property of an `Editor` state.

- `DungeonView` is instantiated with a binding to `Editor`, so changes to it result in calls to `updateNSView`.

- `DungeonView` calls `DungeonSceneView.setEditor()` with the updated `Editor`.

- `DungeonSceneView` instantiates a `GridTool` instance (conforming to `NSResponder`) and sets it as the `defaultResponder` for the scene.

- `DungeonSceneView` receives events, and if not already handled itself, passes them on to `GridTool` for additional handling.

- `DungeonSceneView` pushes back changes to the selected tool (e.g. from events) through its `DungeonSceneViewDelegate` protocol, which is implemented by `DungeonView.Controller`, updating `Editor` via its `Binding`.

- `GridTool` queries the `DungeonScene` for nodes, converts coordinates, updates state, as necessary to perform its tasks. It may also actively modify scene properties like the camera, but also the nodes themselves[^1].

- `DungeonScene` reports back changes in camera and other state by updating the `Dungeon` model.

- `GridTool` performs final updates by committing changes to the `Dungeon` model.

[^1]: Ideally we'd never move scene nodes, except by updating the model, and responding to those updates. Unfortunately SwiftUI heavily rate limits view updates to only a few per second... and we want at least 60 fps.

## Project Layout

- **MaterialPlane/**: The application
  - `Model/`: The `Dungeon` data model and related components.
     - `Dungeon/`: The `Dungeon` model, its maps, tokens, cameras and effects.
     - `Asset/`: The files of maps and tokens, and where they are kept before they are saved.
     - `Library/`: Content imported from 5etools and Homebrew.
        - `Origin/`: Where content is read from, the cache of files fetched from there, and the GitHub API model.
        - `Catalog/`: The catalog of sources an origin offers.
        - `Import/`: Importing a batch of sources, and its progress.
        - `Store/`: SwiftData model types that store imported `FifthEdition` data, and their artwork.
     - `State/`: Model types for SwiftUI state.
  - `Scene/`: SpriteKit `DungeonScene` and related components.
  - `Utilities/`: Extensions to library types and utility components.
  - `Views/`: SwiftUI views.
     - `Commands/`: SwiftUI menu commands.
     - `Toolbars/`: SwiftuI toolbars.

- **MaterialPlaneTests/**: Unit tests.
   - `Resources/`: Test resources.
   - `Snapshots/`: Snapshots for test result comparisons.

- **FifthEdition/**: Swift package for 5eTools data parsing.

## Model

### Campaign

Campaigns are for organization, primarily interacted with at the "Welcome" level.

They have:

- Dungeons
- Players

Campaigns link to D&D Beyond for themselves, and for Players.

When a Dungeon is created within a Campaign, it inherits the Players from it, and updates to the Players are saved back to it.

### Dungeon

Dungeons are the "document" of the model, they're what the Dungeon Master creates and edits, and what the Players see.

They have:

- Campaign, optional; this links Dungeons together, but isn't necessary.
- Players, inherited from the Campaign.
- Maps
- Encounters
- Tokens

### Map

Maps are what we play on. Dungeons can have one or more of them, reflecting different areas, or floors. They can be laid out on separate screens, optionally aligned to each other as floors, or side by side on a single screen.

They have:

- Rooms
- Area Effects

### Rooms

Maps start with a single map-wide room, but can be edited into multiple rooms reflecting boundaries of vision. Rooms track whether they've been revealed, or partially revealed.

### Encounters

Encounters are how we play. Since monsters can move between maps just as players do, they're a property of the Dungeon, not the individual Map, though become associated with them simply though the reality of where the tokens are.

They have:

- Tokens

### Tokens

Tokens represent both Monsters and Players, they have a position with the Dungeon, and stat blocks, and other relevant information including conditions.

They have:

- Area Effects

### Area Effects

Area Effects track light, vision, spells, features, and such. They appear on the map as tokens do, they can be attached to the map itself, or attached to tokens (in which case they move with them).
