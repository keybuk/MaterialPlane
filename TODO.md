# v0.4
- [ ] 0.3 Can't import current 5etools
- [ ] Add .Debug to bundle identifier

## Import
- [x] Asks about import every time you open a new window if you say Later
    - Probably spawns multiple import tasks then
- [x] Import progress window (simple)
- [x] Import books.json
- [ ] Import tests

- [ ] Switch Process.run to Subprocess?
    https://github.com/swiftlang/swift-subprocess
- [ ] AsyncAlgorithms and chunked to do progress reporting instead of delegate - yaaaaas

- [ ] Make importing more parallel if we can
    - actor is running on main thread?
                MainActor.preconditionIsolated() // WAT
            - unless made in nonisolated async/concurrent method
    - JSON Decode on @concurrent, can return because Sendable
    - async let JSONDecoder()... / await
        - kinda works like task

    - Task is always unstructured, Task Group/async let are structured
    - Task.checkCancellation() throws
    - group.addTaskUnlessCancelled
    - @concurrent means background thread?
        - Also Task.detached
    - nonisolated?
    - nonisolated(nonsending) - stay on the same actor but be nonisolated?
    - Sendable?
        - @unchecked Sendable - I promise this class is safe
    - isolation: isolated (any Actor)? = #isolation
    - MainActor.run might be a bug?
        - can just await on a @MainActor function
        - Task { @MainActor in }
        
        nonisolated func latestContent(modelContext) async - or just return id

- [ ] Non-error import warnings (missing tokens, etc.)
    
- [ ] Create a filter list and use for CreatureIndex
    - [x] Import cover images
- [ ] Finish parsing Bestiary
    - [ ] Would need to support _copy and _versions
    - [ ] variant
    - [ ] Legendary Groups
- [ ] Import version (re-import to get books and stat blocks)
- [ ] Update Creatures in existing Maps

## Icon
- [ ] Dragon Head Icons
    - Red, Green, Blue, White, Black
    - Bronze, Silver, Gold

# v0.5
- [ ] Cameras could be @dynamicMemberLookup

## Events/Tools Refactor
- [x] Editor rather than selectedTool
- [x] Effect as a tool, then specific effect as secondary variable
- [ ] Non-sticky tools/default rework
- [ ] I suspect all `*Tool` code will move to `*Node`
- [ ] Escape should cancel the current tool
- [x] Dynamic secondary toolbar
- [ ] Responder chain?
    - Seems like Select/Hand will now be part of DungeonSceneView again
    - Hit test to see node that can handle it
        - Sticky mouse handling
        - Also applies to flagsChanged
    - What handles keyboard? First responder node?
    - ProjectionNode steals input somehow
- [ ] Unit test DungeonSceneView event handling

- [ ] Cursors
- [ ] Edge panning

## Grid Tool
- [x] Add grid size selector for node
- [ ] Use in GridNode/Tool
    - How? Should DungeonSceneView set this on every GridNode, or should GridNode get it from scene.view? or just y'know `static var` doofus
- [ ] Apply when scaling map
- [x] Save in maps

- [ ] Hide map grid nodes while gridding
    - Map grid while gridding should be image-pixels?
    - Map grid while gridding should snap to image pixels

- [ ] Undo after Grid didn't draw
    - I think this that the GridNode properties aren't reset

- [ ] GridNode tests

## Selection Node refactor
- SelectionNode doesn't move correctly when rotated
- Shift-click through objects under cursor

- SelectionNode + SelectNode and tests

## Drag and Drop
- Dragging and dropping suddenly works, but image isn't rotated
- Unconstrained drop
- Drag and Drop:
    - Tokens
    - Maps
    - Stickers (add)
    - File Promises

## More
- Context menu
    - Move front/back forward/backward
- Grouping with Set<Key> ?
- Player Versions

- Inspector linking

- Missing unit tests (some on branch)

- DungeonSceneView Tests would be nice

- Update HACKING and CLAUDE
- String catalog, use Text(), String(localized: ...)
- Accessibility in UI

# Animated Maps
- Grid doesn't appear (size starts as 0)
- Map doesn't appear until mouse wiggled (??)
- Map lost when unsaved document is reloaded

# Editing
- Tokens
    - Rotate
    - Resize
- Areas of Effect
- Ruler
- Rooms

# Vision
- Vision
- Vision needs shapes/effects
- Vision needs rooms
- Rooms/effects need Inspector

# Stat Blocks

# Features
## 5eTools Parsing
- [x] Check GitHub for release on startup
    - [x] API implementation
    - [x] Check for permission
    - [ ] Display or link to release notes
        - Can't obviously do this with the confirmation/alert dialog.
        - Maybe we don't want to popup every release anyway.
- [x] Download releases from GitHub into cache
    - [x] API implementation
    - [x] Downloading UI
- [ ] Parse 5eTools Schema
    - [x] Books/Adventures List
    - [ ] Bestiary
        - Mostly done, just not parsing actions/etc. text yet
        - [ ] Bestiary Fluff (images, text)
        - [ ] Legendary Groups
    - [ ] Conditions
    - [ ] Items
    - [ ] Spells
    - What else is useful?
- [x] SwiftData model to index data
    - [x] Import from downloaded data atomically
    - [x] Collect tokens from image zip into app directory
- [ ] Parse 5eTools Data for rendering
    - See `js/parser.js` and `js/render.js`
    - [ ] Books/Adevntures
    - [ ] Bestiary
    - [ ] Conditions
    - [ ] Items
    - [ ] Spells
- [ ] Allow import tasks to be cancelled
- [ ] Homebrew Editor
- [ ] Additional Data, e.g. minis
    - [ ] Exportable/shareable

## Welcome
- [ ] Most recently played campaigns
- [ ] Create new campaign
- [ ] Create new dungeon
    - [ ] Name the dungeon
    - [ ] Select campaign (or none)
- [ ] Most recently opened dungeons in welcome list
- [ ] D&D Beyond sign-in (hopefully we can use auth cookies for API requests)
- [ ] 5eTools update check

### Document Management
- [x] New dungeon file
- [x] Open dungeon file
- [x] Open recent dungeon file from menu
- [x] Save dungeon to file
- [x] Autosave
    - This is triggered by registering an undo action
- [x] Duplicate dungeon file
- [x] Save As new dungeon file
- [x] Restore old version
- [x] Tabs/Windows

## Dungeon Master View
- [x] Holodeck grid
    - [x] Grid appears beneath maps
    - [ ] Grids over maps use a blend mode or shader
- [x] Toolbar
- [x] Save camera position in Dungeon

### Camera
- [x] Pan using touchpad
- [x] Zoom using touchpad
- [x] WASD
- [x] ⌘ + zoom in (toolbar, menu)
- [x] ⌘ - zoom out (toolbar, menu)
- [x] ⌘ 0 reset zoom (toolbar, menu)
    - [x] ⌘ 0 uses physical screen size so a 5 ft grid square is 1 inch
- [x] ⌘ 9 zoom to fit (menu)
- [ ] Zoom to fit map (menu)
    - Fits one map to the view
    - Could be what "Zoom to fit" should be, with all more being special

### Import Map
- [x] Import from dialog box
    - [x] Copy file into temporary directory, then to final location on save
- [x] Places straight onto the grid at the default position
- [ ] Autodetect grids on maps
- [ ] File format that contains the reference grid with the map
- [ ] Drag and drop map from Finder as image/video
- [ ] Drag and drop map from Safari/Mail/etc. as FilePromise

#### Multiple Maps
- [ ] Place multiple maps left-to-right with spacing
- [ ] Line-up maps to create floors
    - Should be easy by snapping to each other’s grids
- [ ] Floor UI
    - Think this is just a general map UI that doesn't care whether on same floor or different
- [ ] Break up a map into multiple maps (tool?)
    - [ ] Inherit scaling and grid alignment

#### Inspector
- [ ] While selected, show map details in Inspector
- [ ] Show/hide grid
- [ ] Edit grid position/size numerically
- [ ] Base map height

### Pan Tool
- [x] Hand icon
- [x] Click and drag with mouse
- [ ] Cursor should be a hand while panning

### Grid Tool
- [x] Grid icon
- [x] Click and drag a square over the map
- [x] Rescale the map to match drawn grid square
    - [x] ⌥ for non-square maps (grid is always square)
- [x] Grid is a property of the map
- [ ] Cursor should be a crosshair while gridding
- [ ] Grid disappears while near an intersection
- [ ] Popover/accessory toolbar on grid tool button to adjust drawn grid size
    - Underlying grid is always 5x5, but lets you draw on maps using 10x10 etc.
- [x] Escape while dragging aborts drag
- [ ] Camera edge-panning while dragging
- [ ] Rearrange maps and tokens when scaling
    - This kinda starts to suggest tokens are sitting on a map.

### Add Token
- [x] Import from dialog box
    - [x] Copy file into temporary directory, then to final location on save
    - [x] Creates a Player token without a Creature
- [ ] Drag and drop map from Finder as image
    - Tokens are square and <= 1024px to distinguish from maps
    - Can we detect transparency too?
- [ ] Drag and drop map from Safari/Mail/etc. as FilePromise
- [x] Drag from sidebar to drop on grid
    - [ ] BUG: Drop location doesn't look right when view is rotated
- [x] Added token is selected
- [ ] ⌥ drop unconstrained
- [x] Escape to cancel drop
- [ ] Camera edge-panning while dragging
- [x] Size is automatic, and grid-specified
- [ ] ~~Tokens should appear on player view while being dropped~~

#### Inspector
- [ ] While selected, show stat block in Inspector
- [ ] Visibility: DM-only or All
    - Selectable before dropping
- [ ] Set height numerically

### Select Tool
- [x] Pointer icon
- [x] Click to select under cursor
- [x] ⌘ click to add under cursor
- [x] ⌃ click to remove under cursor
- [x] Drag to box select
- [x] ⌘ drag to add more box
- [x] ⌃ drag to box remove by box
- [x] Drag to directly move
    - Selects under pointer if nothing selected
    - If something selected, drag has to be on selected token
- [x] ⌘ A to select all
- [x] ⌘ ⌥ A to select none (menu)
- [x] ⌘ ⇧ I to invert selection (menu)
    - Not sure how useful this is compared to "Select None"
- [x] ⌘ * zoom to selection (menu)
- [x] Escape while dragging aborts drag
- [ ] Camera edge-panning while dragging
- [x] Pan camera while dragging
- [x] Zoom camera while dragging
- [x] Selection is an undoable action

### Selection
- [x] During selection, outline tokens that will be selected
- [x] After selection, draw selection box around entire area selection
    - [x] Selection box does not appear on player view
    - [ ] BUG: Selection box isn't perfectly aligned to grid
        - Maybe depends on token size and camera scale
- [ ] Mouse cursor changes over selection to hand (moves)
- [x] Drag selection to move, snapped to grid
    - [x] ⌥ drag for unconstrained
    - [x] Save as an undo action
    - [ ] Show total movement in feet
        - [ ] Exact or diagonal ruling
- [ ] ~~Tokens move on player view during drag~~
- [x] Grid movement using arrow keys
    - [ ] Treat all movement of an object as a single action
    - [ ] Show total movement

### Editing
- [ ] Resize handles on corners when single object (or group)
    - [ ] Mouse cursor changes over handles to resizing
- [ ] Drag out handles to resize by grid
    - [ ] ⌥ drag unconstrained
    - [ ] Drag fixed aspect unless ⌥ held down at click time (after which ⌥ means unconstrained)
- [ ] Show anchor point when single object (or group)
    - [ ] Drag to move to standard points
        - [ ] ⌥ drag to anywhere, even outside of object
- [ ] Rotate handle appears when single object (or group)
    - [ ] Rotate handle is a line and a box
    - [ ] Drag to rotate snapping to 45° increments
        - [ ] ⌥ drag for unconstrained

### Clipboard
- [x] ⌘ X Cut
- [x] ⌘ C Copy
- [x] ⌘ V Paste
- [x] Delete
- [x] ⌘ D Duplicate (with menu item)

### History
- [x] ⌘ Z Undo
- [x] ⌘⇧ Z Redo
- [ ] History should be pervasive and stored with the dungeon
- [ ] History can be rendered as breadcrumbs for any token (where it’s been)

### Area of Effect Tool
- [ ] Cone: drag from origin point to distance
- [ ] Cube: drag from point to distance
- [ ] Cylinder: drag from center point to radius
    - [ ] Display height, default to width
    - [ ] Drag or type to change height
- [ ] Emanation: drag from point to radius
    - [ ] Secondary drag to change object radius if not on token
- [ ] Line: drag from origin to distance
    - [ ] 5 ft width, drag or type to change
- [ ] Line of sight: acts as a line, from grid squares, shows corner-to-corner box
    - Token to token acts as “is in my line of sight” - e.g. Fear
    - Token/grid to grid acts as “can I see this space/this space see me”
- [ ] Sphere: drag from point to radius
- [ ] All drags are in grid size unless ⌥ held for unconstrained
- [ ] Snaps to token or grid, unless ⌥ held at initial click
    - [ ] Grid snapping is intersections
    - [ ] Token snapping is center
- [ ] When snapped to a token, effect becomes attached to that token
- [ ] When snapped to the grid, effect becomes attached to the map
- [ ] Effects are drawn as a layer under tokens

#### Editing
- [ ] Effects are selectable and editable objects
- [ ] Effects highlight tokens while being drawn and while selected
    - [ ] Takes heights into account
- [ ] Effects highlight grid squares while being drawn and while selected
- [ ] Click on radius or height text to edit directly
- [ ] Before drawing, handles for grid intersection points appear to indicate snap points
- [ ] Before drawing, handles for tokens near mouse appear to indicate snap/associate point
- [ ] Base height above the map, defaults to room height, adjustable in inspector

#### Inspector
- [ ] While selected, show effect details in Inspector
- [ ] Toggle on/off
- [ ] Effects applying lighting to their area (see Rooms)
- [ ] Dot color picker
- [ ] Visibility: DM-only or All
- [ ] Associate effect with spell
    - [ ] Title search
    - [ ] Filter
    - [ ] Show spell text in inspector when selected
- [ ] Associate effect with custom label
    - Pressing enter on the search box with no results just sets that as the text
- [ ] Create and add effect, or choose effect and create

### Measure Tool
- [x] Ruler icon
- [ ] Works just like area of effect, draws a line, and shows the distance
- [ ] Is an object on the map, selectable and deletable
- [ ] Base height above the map, defaults to room height, adjustable
- [ ] Can adjust height of map points at each end separately
- [ ] Ends can be attached to tokens, takes into account height, so shows X, Y and lateral

### Rooms Tool
- [ ] Good toolbar icon
    - Not sure what works for this
- [ ] Map starts off with default single room spanning the map
- [ ] Tool when first used removes the default room to create a new one
- [ ] Rooms are painted with tile brush, circle brush, rectangle, or circle
- [ ] Each draw creates a new room
- [ ] ⌘ draw to add to current last room
- [ ] ⌃ draw to subtract from current room
- [ ] Escape while dragging aborts drag
- [ ] Rooms don’t overlap
- [ ] Click to select room
- [ ] Create joins between zones (Doors) that can be toggled
    - [ ] Draw across grid squares, snapping to key points
    - [ ] Drag to make wider than one grid square
    - [ ] ⌥ drag for free-form
- [ ] Render rooms and breaks with feathering so we can see the map walls
- [ ] Rooms have a floor height

#### Inspector
- [ ] While selected, show room details in Inspector
- [ ] Rooms have ambient light
    - Environment
    - Bright
    - Dim
    - Dark
    - Toggle whether light makes lighter or dark makes darker
    - Magical (can’t be overridden except by overrides magic)
    - Dark vision (dark to dim, dim to bright)
- [ ] Environment light is Bright/Dim/Dark

## Player View
- [x] Don't show hologrid on player view
    - Maybe show a lighter grid?
- [x] Player view of Dungeon
- [x] Player and Dungeon Master views connect through the shared model
- [x] Save camera position in Dungeon
- [x] Player view has same Camera controls and shortcuts
- [x] Closing DM view closes player view

### Player Camera
- [ ] Tool to move the player camera
- [ ] Draw as different kind of box on screen, above everything else
- [ ] Drag to move it around, so mouse is a hand on it
    - [ ] ⌥ to drag unconstrained
- [ ] Usually has fixed size, but can zoom it in and out if you need to
    - [ ] Hold ⌥ while hovering over it to reveal corner resize handles
    - [ ] One-click to return to correct scale
- [ ] Rotate handle like selection box
- [ ] Rotates the player screen, not the maps
- [ ] Escape while dragging aborts drag

### External Screens
- [x] Detect physical size of window's screen and adjust display size
- [ ] Override physical size of screen (even if not attached)
    - [ ] Save screens as they're detected or used
- [x] Detect available external screens
    - [x] Menu items to connect to screens
    - [ ] Suggest connecting to screen (find right balance here)
    - [ ] Automatically connect to previously used screen
- [ ] Prompt/button/menu to show current dungeon on screen
    - Switch between dungeons by changing Session
- [ ] Closing DM view clears the screen
- [ ] Player screens share camera or have separate?
    - [ ] Show all screens/sizes on DM view
    - If shared, rotation might need to be separate?
    - If not shared, use additional roles as enum `.screen(id)`
- [ ] External screens inhibit screensaver

### Player Maps
- [ ] Spoiler reveal button
    - This is a togglable Map property
- [ ] Tokens on maps are hidden with the map
- [ ] Tokens outside of maps are always hidden?

### Player Versions
- [ ] Menu item (tool?) to pick the player version
- [ ] Open dialog
- [ ] Creates an alternate appearance for the map, not a group
- [ ] Shares position/scale/etc.
- [ ] Render player alternates on player view
- [ ] Apply to tokens etc. too
- [ ] Tokens can select alternate via open dialog
    - [ ] Or alternate token by searching
- [ ] Multiple alternates per object, select which one (separate player selection)
- [ ] Shows alternate player versions of objects

### Vision
- [ ] Rendered on DM screen as opacity overlays
- [ ] Player screen, fully affects what is visible
- [ ] Time of day sets Environment light (bright/dim/dark) that’s the default for a room
- [ ] Darkness is black
- [ ] Dim light is grey scale
- [ ] Bright light is normal rendering
- [ ] Use actual D&D vision rules
- [ ] Any room that has a player token in it is visible (according to its light)
    - But corners
- [ ] Any room with a connected door to a visible room (that’s open) is also visible
    - But not around corners?
- [ ] Rooms without tokens are invisible (but may have been visited)
- [ ] Apply area of effects (especially from players)
    - These have ranges, so a dark room with dark vision is only partially revealed, while a dim room is partially bright with the remainder dim

### Fog of War
- [ ] Once a room or area has been revealed, the reveal is sticky
- [ ] Revealed, but outside current vision, is rendered as a sketch/line drawn effect
- [ ] Tokens within this area are not updated, they are shown where last seen (shadow)
- [ ] If token becomes visible somewhere else, then its shadow is removed
- [ ] DM sees real token and also shadow token (draw arrow between them?)
- [ ] Invisible monsters are rendered the same way, Player sees last seen as shadow, DM sees actual location
- [ ] Invisible players are rendered translucent/glassy in actual location for both
- [ ] Track monster vision in darkness too
    - DM needs to see what monster can see
    - DM should get shadow tokens for players too (where monsters think they are)

## Encounters
- [ ] Dungeons start with a default encounter
- [ ] Encounters are per-dungeon not per-map
- [ ] Name encounter
- [ ] Add multiple encounters
- [ ] Use players from campaign to calculate difficulty (either rules?)
- [ ] If an encounter is running, there is a round number, and a turn order
- [ ] Area of Effects, Tokens, etc. placed during Encounters remember when and who
    - ie. magical darkness in Round 3 on Kevin’s turn is shown as such in the UI
- [ ] Delete association (makes it as if placed outside encounter)
- [ ] Move monsters between encounters easily
    - Use the default encounter if not a combatant, and make encounters for the rest

### Add Monster
- [x] Search by name or browse, uses 5etools
    - [ ] Title search
    - [ ] Filter
    - [ ] More later
- [ ] Creature is added to campaign as a schema copy
    - Usually edit this one
- [ ] Enter/button adds to encounter and goes to mouse-attached click to drop
    - Monster can be in encounter without adding to map (surprise guests)
- [ ] Click + button to drop in middle of map, aligned to grid
- [ ] Clicking + or dragging again creates another copy of the monster
- [ ] Adjustable hit points
- [ ] Default from Global setting
    - Use standard (half and round down)
    - Range adjustment slider (unit, ie. can set 65% of standard)
    - Really these two are the same slider, with gravity in the middle
    - Or Random roll within range
- [ ] Token has same settings, slide to adjust, roll for random, or just type in box
- [ ] Ally/Enemy/Neutral
    - Affects visibility to both DM and Player
- [ ] Stat block in inspector on right
- [ ] Summary in encounter on left
    - AC
    - HP, HP Max
    - Initiative Bonus
- [ ] DM Notes can be added to any token, either for encounter or stat block
    - e.g. a token could have a note saying which box of minis its in
- [ ] Monsters added during encounters remember round/turn and roll initiative
    - Whose turn it is gives default visibility
- [ ] Conditions, Height, etc.

### Add players
- [ ] Automatically brought in from campaign
- [ ] Associate with D&D Beyond character sheets
- [ ] Summary/States come from D&D Beyond
- [ ] Same flow as monsters
- [ ] Click + to drop or drag, align to grid unless ⌥
- [ ] Size is automatic
- [ ] Dark vision is handled with an area of effect attached to the token
- [ ] Any effect, condition, etc. added to a player is saved to the campaign
- [ ] Alternates, Conditions, Height, etc.

### Initiative
- [ ] Pick an encounter and start it
- [ ] Default is all players on map, but can exclude some
- [ ] Auto-roll option for monsters
- [ ] Enter initiative values
- [ ] Monsters without initiative are not in the turn order (can be added any time)
- [ ] Track round and turn order
- [ ] Encounter appears in left expanded, can be toggled
- [ ] Initiative order appears along top of screen BG3-style
- [ ] Left to right (matches our right-to-left physical) but can be flipped
- [ ] Monsters are grouped by showing ×3 rather than 3 copies
- [ ] Click to separate and then can drag one out
- [ ] Monsters/players can be dragged around in list or at top into any order
- [ ] Drags a group together, unless click first, then drag one
- [ ] While doing this, place clear spaces between initiative numbers and show them
- [ ] Let the actual placement be anywhere
    - Remembers the original initiative roll
- [ ] New monsters/players added to encounter remember turn, and appear in initiative once they’re given one
- [ ] Next turn button

### Conditions
- [ ] Apply damage
- [ ] Apply healing
- [ ] Adjust hit point max
- [ ] Adjust temp HP
- [ ] Add condition (standard set)
- [ ] If under an area of effect, remembers that - so the stat block shows the spell attached
- [ ] So conditions are free form or attached to an effect
- [ ] Show hit points bar (DM only) above token and/or initiative tracker
- [ ] Bloodied effect (Player visible)
- [ ] Invisible affects visibility of token
    - Record DC to break it
- [ ] Height of token
- [ ] When conditions applied a ring is drawn around the token visible to all
- [ ] Single ring shows one condition with color/icon
    - Icons for standard effects
    - Icon for spell
    - Other effect
    - Show text name if room
- [ ] Each additional condition adds a segment to that ring

### Affected Tokens
- [ ] Attached tokens show their current effects in the inspector
- [ ] Can toggle the effects without deleting
- [ ] Can delete
- [ ] Can be detached (drops on map at current location)
- [ ] Map attached can be token-attached (ie. Picked up the torch)

### Effects
- [ ] When selected the affected monsters can be iterated in the inspector
- [ ] Shows token on map, shows stat block in inspector, etc.
- [ ] If condition, damage, etc. applied with effect selected, the effect is recorded as the source
- [ ] Area effect can stay on the map, or be removed
- [ ] When removed, option to remove conditions or leave them (still remembers where)

Make sure that this works for all of the spells and features we can think of; e.g. fire spells, ray of frost, moonbeam, difficult terrain, fear.

Also should work exactly the same for vision and light character options, e.g. Phlope pulls out sun sword, just turn on the bright/dim light effects for it

Also should work for map creation of light/dark sources, or dropping torches

## Campaign
- [ ] Player tokens
- [ ] Player levels
- [ ] Other player stats, e.g. Passive Perception
- [ ] Persist effects on players to campaign, apply when opening map
- [ ] Books and Adventures
    - [ ] Default for filtering

# Later
## Touch Screen
- [ ] Should mostly work, but filter events a lot to the grid to match tokens.

## Welcome
- [ ] Tutorial pop-overs (shown first time they would be seen)

## Library
- [ ] Import maps from 5etools Books/Adventures
    - Summarized in generated/gendata-maps.json
- [ ] Use grid in map data
- [ ] Use area points in map data to create rooms

- [ ] Import other images from 5etools Books/Adventures
- [ ] Show image on player screen

## Player App
- [ ] Other apps/iPads could be a player view
- [ ] Send the map bundle (player assets to keep down on size)
    - Trust them for vision/fog
- [ ] Send model changes from the undo manager
- [ ] They control their own camera
- [ ] Could be given control of their own token too
- [ ] Add area effects on their turn

### iPad App
- [ ] Ideally shares much of the code
- [ ] NSImage vs UIImage
- [ ] NSColor vs UIColor
- [ ] DungeonSceneView is AppKit, but could make a UIKit version with shared code
- [ ] Most of everything else is SwiftUI anyway

## Grid Tool
- [ ] Hex Grids

## Select Tool
- [ ] Select and resize the map
    - Not sure I want this, grid tool is the right way
    - But we do want to be able to move and rotate maps
- [ ] Rotate maps

### Grouping
- [ ] Group selection together
- [ ] Ungroup selection
- [ ] Group is selected as single entity
    - [ ] ⇧ click to select within group?

## Layers
- [ ] Start off with: Map, Grid, Effects, Tokens
- [ ] Later we can add an object layer
- [ ] To Front, Forward, Backwards, To Back
- [ ] Layer UI to select items and re-order by dragging
    - Since updates selection, other tools work
- [ ] Group and ungroup from layer UI
- [ ] Move to other layers

## Room Tool
- [ ] Merge rooms
- [ ] Impassable squares
    - Use for measure and distance calculations
- [ ] Difficult terrain
    - Use for measure and distance calculations

## Area of Effect Tool
- [ ] Animated/shader effects
- [ ] Group effects, e.g. “bright light for 15, dim light for another 15” group together and togglable as one
    - Save them against spells

## Custom Monster
- [ ] Open dialog
- [ ] Pick token
- [ ] Size is 1 but easy to change
- [ ] Derive stats from existing monster, or fill out from scratch
- [ ] Editable stat block in inspector
- [ ] Also clicking edit on an existing token creates a copy of the monster and makes it editable
