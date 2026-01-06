# Features
## 5eTools Parsing
- [x] Check GitHub for release on startup
    - [x] API implementation
    - [x] Check for permission
- [x] Download releases from GitHub into cache
    - [x] API implementation
    - [ ] Downloading UI
- [ ] Parse 5eTools Schema
    - [ ] Bestiary
        - Mostly done, just not parsing actions/etc. text yet
    - [ ] Conditions
    - [ ] Items
    - [ ] Spells
    - What else is useful?
- [x] SwiftData model to index data
    - [x] Import from downloaded data atomically
    - [x] Collect tokens from image zip into app directory
- [ ] Parse 5eTools Data for rendering
    - See `js/parser.js` and `js/render.js`
    - [ ] Bestiary
    - [ ] Conditions
    - [ ] Items
    - [ ] Spells
- [ ] Homebrew Editor

## Welcome
- [ ] D&D Beyond sign-in (hopefully we can use auth cookies for API requests)
- [ ] Shows campaigns
- [ ] Create new campaign
- [ ] Create new dungeon
    - [ ] Name the dungeon
    - [ ] Select campaign (or none)

## Dungeon View
- [x] Holodeck grid
    - [x] Grid appears beneath maps
    - [ ] Grids over maps use a blend mode or shader
- [x] Toolbar

### Camera
- [x] Pan using touchpad
- [x] Zoom using touchpad
- [x] WASD
- [x] ⌘ + zoom in (toolbar, menu)
- [x] ⌘ - zoom out (toolbar, menu)
- [x] ⌘ 0 reset zoom (toolbar, menu)
- [x] ⌘ 9 zoom to fit (menu)

### Import Map
- [x] Open dialog
- [x] Places straight onto the grid at the default position

### Pan Tool
- [x] Hand toolbar icon
- [x] Click and drag with mouse
- [ ] Cursor should be a hand while panning

### Grid Tool
- [x] Grid toolbar icon
- [x] Click and drag a square over the map
- [x] Rescale the map to match drawn grid square
    - [x] ⌥ for non-square maps (grid is always square)
- [x] Grid is a property of the map
- [ ] Cursor should be a crosshair while gridding
- [ ] Grid disappears while near an intersection
- [ ] Popover on grid tool button to adjust grid size
    - [ ] 5x5 by default
    - [ ] Sizes greater than 5x5, draws 5x5 grid in lighter lines
- [ ] Escape to end tool while dragging

### Select Tool
- [ ] Pointer icon
- [ ] Click to select under cursor
- [ ] ⇧ drag to box select
- [ ] ⌘ click to add under cursor
- [ ] ⌘ ⇧ drag to add more box
- [ ] ⌃ click to remove under cursor
- [ ] ⌃ ⇧ drag to box remove by box
- [ ] ⌘ A to select all (menu)
- [ ] ⌘ ⇧ I to invert selection (menu)
- [ ] ⌘ * zoom to selection (menu)
- [ ] Escape while dragging aborts drag
- [ ] Pan camera while dragging
- [ ] Zoom camera while dragging
- [ ] Escape to end tool while dragging

### Selection
- [ ] Black/white marching band box, or just white
- [ ] Blue/white circles on corners, or white boxes
- [ ] Mouse cursor changes over handles to resizing
- [ ] Mouse cursor changes over selection to hand (moves)
- [ ] Drag out handles to resize by grid
    - [ ] ⌥ drag unconstrained
    - [ ] Corners drag fixed aspect unless ⌥ held down at click time (after which ⌥ means unconstrained)
- [ ] Show anchor point and allow to be moved to standard positions
    - [ ] ⌥ drag to anywhere, even outside of object
- [ ] Rotate and anchor appear when single object (or group)
- [ ] Rotate handle is a line and a box
- [ ] Drag to rotate snapping to 45° increments
    - [ ] ⌥ drag for unconstrained
- [ ] Anchor point is a circle
- [ ] Drag to move to standard points
    - [ ] ⌥ drag to move anywhere, including outside the item
- [ ] ⌘ D Duplicate (menu item)
- [ ] Grid movement using arrow keys

### Clipboard
- [ ] ⌘ X Cut
- [ ] ⌘ C Copy
- [ ] ⌘ V Paste
- [ ] Delete

### History
- [ ] ⌘ Z Undo
- [ ] ⌘⇧ Z Redo
- [ ] History should be pervasive and stored with the map
- [ ] History can be rendered as breadcrumbs for any token (where it’s been)

### Area of Effect Tool
- [ ] Cone: drag from origin point to distance, then set width with second drag
- [ ] Cylinder: drag from center point to radius, then set height with second drag
- [ ] Line: drag from origin to distance, set width
- [ ] Cube: drag from point to distance
- [ ] Sphere/Emanation: drag from point to radius
- [ ] Line of sight: acts as a line, from grid squares, shows corner-to-corner box
    - Token to token acts as “is in my line of sight” - e.g. Fear
    - Token/grid to grid acts as “can I see this space/this space see me”
- [ ] All drags are in grid size unless ⌥ held for unconstrained
- [ ] Snaps to token points or grid, unless ⌥ held at initial click
    - Prioritize points while snapping
    - Corners (high priority)
    - Center (middle priority)
    - Mid-sides (low priority)
- [ ] When snapped to a token, effect becomes attached to that token
- [ ] When snapped to the grid, effect becomes attached to the map
- [ ] Becomes a selectable object (under tokens)
- [ ] When selected, handles for tokens appear under mouse, as do grid key points
- [ ] Map-attached effects retain grab handles to move and rotate them
- [ ] Change the height above the grid just like a token
- [ ] Tool to change the light of an effect (same as room)
- [ ] Dot color picker
- [ ] Associate effect with spell
    - Title search
    - Filter
- [ ] Associate effect with custom label
    - Pressing enter on the search box with no results just sets that as the text
- [ ] Create and add effect, or choose effect and create
- [ ] Effect is DM-visible or Player-visible
    - default based on who's turn it is
    - show boundaries of player-visible effects regardless of vision

### Attached Tokens
- [ ] Attached tokens show their current effects in the inspector
- [ ] Can toggle the effects without deleting
- [ ] Can delete
- [ ] Can be detached (drops on map at current location)
- [ ] Map attached can be token-attached (ie. Picked up the torch)

#### Affected Tokens
- [ ] While creating an area of effect, all affected tokens are highlighted
- [ ] Takes into account height
- [ ] Placed area of effects also highlight the token
    - DM-visible just for DM, Player-visible for player
- [ ] Toggleable, off by default for lighting effects
- [ ] When selected the affected monsters can be iterated in the inspector
- [ ] Shows token on map, shows stat block in inspector, etc.
- [ ] If condition, damage, etc. applied with effect selected, the effect is recorded as the source
- [ ] Area effect can stay on the map, or be removed
- [ ] When removed, option to remove conditions or leave them (still remembers where)

Make sure that this works for all of the spells and features we can think of; e.g. fire spells, ray of frost, moonbeam, difficult terrain, fear.

Also should work exactly the same for vision and light character options, e.g. Phlope pulls out sun sword, just turn on the bright/dim light effects for it

Also should work for map creation of light/dark sources, or dropping torches

## Measure Tool
- [ ] Works just like area of effect, draws a line, and shows the distance
- [ ] Is an object on the map, selectable and deletable
- [ ] Can adjust height of map points at each end separately
- [ ] Attached to tokens, takes into account height, so shows X, Y and lateral

### Rooms
- [ ] Map starts off with default single room spanning the map
- [ ] Tool when first used removes the default room to create a new one
- [ ] Rooms are painted with tile brush, circle brush, rectangle, or circle
- [ ] Each draw creates a new room
- [ ] ⇧ draw to add to current last room
- [ ] ⌃ draw to subtract from current room
- [ ] Escape while dragging aborts drag
- [ ] Rooms don’t overlap
- [ ] Click to select room
- [ ] Create joins between zones (Doors) that can be toggled
- [ ] Draw across grid squares, snapping to key points
- [ ] Drag to make wider than one grid square
- [ ] ⌥ drag for free-form
- [ ] Render rooms and breaks with feathering so we can see the map walls
- [ ] Tool to change the light of a room
    - Environment
    - Bright
    - Dim
    - Dark
    - Toggle whether light makes lighter or dark makes darker
    - Magical (can’t be overridden except by overrides magic)
    - Dark vision (dark to dim, dim to bright)
- [ ] Environment light is Bright/Dim/Dark

## Player View
- [x] Player view windows (mostly debugging)
- [x] Player and Dungeon Master views connect through the shared model
- [ ] Tool to set the player view box, available when there is one
    - [ ] Remembers size and position for each screen separately
    - [ ] Pick which external screen if many options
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
- [x] Detect available external displays
- [x] Select external display to use as player view
- [ ] Save screens as they're detected
- [ ] Change physical size of screen (even if not attached)
    - macOS gives us the physical size in mm via EDID, but just in case
- [ ] Closing DM view should close out associated player screens

### Player Maps
- [ ] Spoiler reveal button, player view starts out with holodeck grid
    - This is a togglable Map property
- [ ] Tokens on maps are hidden with the map
- [ ] Tokens outside of maps are always hidden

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
- [ ] Escape to cancel drop
    - Monster can be in encounter without adding to map (surprise guests)
- [ ] Click + button to drop in middle of map, aligned to grid
- [ ] Drag from encounter to drop on grid
- [ ] ⌥ drop unconstrained
- [ ] Snapping works by top-left-to-top-left since that works best for x2 etc. sizes
    - Middle would be common sense, but doesn’t work
- [ ] Size is automatic, and grid-specified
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

## Vision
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

# Tasks
- [ ] Dirty flags, rather than remembering which functions to call

- [ ] Refactor tool handling out of event functions
    - Tool functions accept and return a state enum

- [ ] Lift option to immediately constrain again

- [ ] BUG: Modifiers being held down sticks WASD
- [ ] BUG: Keyboard keeps panning if we de-focus the window
    - Probably have to always watch for lost focus in all drags etc.
    - Check same for dragging operations
    - Will probably make more sense how this should look once we're saving screens and their properties

- [ ] Drag and drop tokens
    - [ ] Grid snapping should feel good
- [ ] Show where were going to drop monsters and how big
- [ ] BUG: Monsters dont snap right

- [ ] Make sure we're doing the responder chain right, even though it seems to have no effect.

- [ ] Map model, Dungeon.maps, load URL into Data, update() just syncs nodes with model
    - [ ] Place multiple maps left-to-right with spacing
    - [ ] Zoom to fit map (maybe this is what the menu item should be)
- [ ] Token model, Dungeon.tokens, load creature + token data, syncs nodes with model
- [ ] Dungeon autosave URL, create folder, start saving, re-load on state restoration.
- [ ] Save dungeon to file, open from file.
- [ ] Start undo now before we get too deep.

- [ ] Fade in/out PlayerView toolbar gradient when there's no content under it

# Later
## Welcome
- [ ] Tutorial pop-overs (shown first time they would be seen)
- [ ] Can update their ID to re-show on upgrade
- [ ] Pop-over group (if you’ve see V1 you see V1-V2 else V2)

## Map Tool
- [ ] Break up a map into multiple maps
- [ ] Maps have their own grids (but inherit when broken up)
- [ ] Show them separated in 2d space
- [ ] Line-up maps to create floors
    - Should be easy by snapping to each other’s grids

## Player View
- [ ] Other apps/iPads could be a player view
- [ ] Send the map bundle (player assets to keep down on size)
    - Trust them for vision/fog
- [ ] Send model changes from the history system
    - Map is at V73, app requests updates from there, gets each one until V82
- [ ] They control their own camera
- [ ] Could be given control of their own token too
- [ ] Add area effects on their turn

## Touch Screen
- [ ] Should mostly work, but filter events a lot to the grid to match tokens.

## iPad App
- [ ] Ideally shares much of the code
- [ ] NSImage vs UIImage in SpriteKit but that’s about it
- [ ] DungeonSceneView is AppKit, but could make a UIKit version with shared code
- [ ] Most of everything else is SwiftUI anyway

## Grid Tool
- [ ] Hex Grids

## Select Tool
- [ ] Select and resize the map
    - Not sure I want this, grid tool is the right way
- [ ] Rotate maps?
- [ ] Grouping

## Layers
- [ ] Start off with: Map, Grid, Tokens
- [ ] Later we can add an object layer
- [ ] To Front, Forward, Backwards, To Back
- [ ] Layer UI to select items and re-order by dragging
    - Since updates selection, other tools work
- [ ] Move to other layers

## Room Tool
- [ ] Merge rooms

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
