# Hacking

- Format files using <https://github.com/nicklockwood/SwiftFormat>
- If using Xcode:
    - Install the Source Editor Extension.
    - Rebind ⌘S to "Editor → SwiftFormat → Format File" for format on save.

## Toolkits

- SwiftUI for UI code. This keeps things modern and cross-platform, and use Apple idioms and approaches where possible, rather than workarounds/hacks.

- SpriteKit for map drawing. This is a reasonable compromise, it's easier to work with than Core Graphics/Animation since it already creates primitives for layers, groups, items, etc. and much easier to work with than Metal.

- Use AppKit or UIKit where it makes sense. For example the SpriteKit view is hosted inside an AppKit/UIKit view rather than the SwiftUI SpriteView; because life is too short to handle complex events in SwiftUI.

- Use SwiftData for persistence of external data such as the 5etools import, and Campaign tracking since that's mostly just data linking. But store complex schema as encoded Data, with indexable/queryable keys copied into the Model.

- Dungeons are Documents saved to the filesystem or iCloud, and are self-contained. You can mail one to a friend and they'll have everything, except it won't sync to the campaign (but would if you loaded it again).

## Model/View Patterns

The goals of the app, in particular the seperate Dungeon Master and Player scene renderings, lend very well towards Model/View separation.

- Dungeon (Swift) is the pure model, and where updates to maps, tokens, etc. are made. Even the camera view ports exist at this layer, since they are part of the saved state.

- DungeonScene (SpriteKit) reflects this model, for either the Dungeon Master or Players. Changes to the model are observed and update the scene, but it also itself acts as the ViewModel/Controller for editing the scene.

- DungeonView (SwiftUI) hosts the DungeonSceneView, observes changes to the UI models (such as which tool is selected) and updates DungeonSceneView.
  
Example flow:

- DungeonMasterView has a toolbar containing the Select Tool, bound the selected tool property in the Editor state.
- DungeonScene handles the mouse events for the click, using the current tool to determine a selection is being made.
- DungeonScene adds controls around the selected item.

- DungeonScene handles tracking mouse moved events.
- DungeonScene hit-tests the item under the pointer, and relevant control (UI Model), and adjusts the mouse pointer.

- DungeonScene handles the mouse down, move, and up events for a drag.
- DungeonScene adjusts the position/scale/rotation of the Dungeon item according to the delta of mouse movement.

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
