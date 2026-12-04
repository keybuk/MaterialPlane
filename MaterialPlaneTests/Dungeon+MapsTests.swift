//
//  Dungeon+MapsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonInitMapsTests {
    @Test
    func `init() sets empty maps`() {
        let dungeon = Dungeon()
        #expect(dungeon.maps.isEmpty)
    }
}

@MainActor
struct DungeonAddMapFromURLTests {
    @Test
    func `addMap(fromSecurityScopedResource:) adds map`() throws {
        let dungeon = Dungeon()
        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        let key = try dungeon.addMap(fromSecurityScopedResource: url)
        #expect(!dungeon.maps.isEmpty)
        #expect(dungeon.maps[key] != nil)
        #expect(dungeon.maps[key]?.position == .zero)
    }

    @Test
    func `addMap(fromSecurityScopedResource:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        try dungeon.addMap(fromSecurityScopedResource: url)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Import Map")
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo removes map from maps`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        try dungeon.addMap(fromSecurityScopedResource: url)
        undoManager.undo()
        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        try dungeon.addMap(fromSecurityScopedResource: url)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Import Map")
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo then redo restores map`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        let key = try dungeon.addMap(fromSecurityScopedResource: url)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[key] != nil)
    }
}

@MainActor
struct DungeeonAddMapsTests {
    @Test
    func `addMaps(_:) adds map`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: .zero),
        ]
        let keys = dungeon.addMaps(maps)
        #expect(keys.count == 1)

        #expect(dungeon.maps[keys[0]] == maps[0])
    }

    @Test
    func `addMaps(_:) adds multiple maps`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: CGPoint(x: 100, y: 100)),
            Map(position: CGPoint(x: 200, y: 200)),
        ]
        let keys = dungeon.addMaps(maps)
        #expect(keys.count == 2)

        #expect(dungeon.maps.count == 2)
        #expect(dungeon.maps[keys[0]] == maps[0])
        #expect(dungeon.maps[keys[1]] == maps[1])
    }

    @Test
    func `addMaps(_:forKeys:) uses provided keys`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: CGPoint(x: 100, y: 100)),
            Map(position: CGPoint(x: 200, y: 200)),
        ]
        let keys = OrderedSet([Dungeon.Key(), Dungeon.Key()])
        let addedKeys = dungeon.addMaps(maps, forKeys: keys)

        #expect(addedKeys == keys)

        #expect(dungeon.maps.count == 2)
        #expect(dungeon.maps[keys[0]] == maps[0])
        #expect(dungeon.maps[keys[1]] == maps[1])
    }

    @Test
    func `addMaps(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([Map()])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Maps")
    }

    @Test
    func `addMaps(_:actionName:) registers undo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([Map()],
                        actionName: "Add Castle")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Castle")
    }

    @Test
    func `addMaps(_:) undo removes map`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([Map()])
        undoManager.undo()
        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `addMaps(_:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([Map()])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Maps")
    }

    @Test
    func `addMaps(_:actionName:) undo registers redo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([Map()],
                        actionName: "Add Castle")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Castle")
    }

    @Test
    func `addMaps(_:) redo restores map`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let maps = [
            Map(position: CGPoint(x: 100, y: 100)),
        ]
        let keys = dungeon.addMaps(maps)

        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[keys[0]] == maps[0])
    }
}

@MainActor
struct DungeonRemoveMapsTests {
    @Test
    func `removeMaps(_:) removes map`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: CGPoint(x: 100, y: 100)),
        ]
        let keys = dungeon.addMaps(maps)
        let removed = dungeon.removeMaps(keys)
        #expect(removed == maps)

        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `removeMaps(_:) only removes maps that exist in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.removeMaps([Dungeon.Key()]).isEmpty)
        #expect(dungeon.maps.isEmpty)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `removeMaps(_:) removes multiple maps`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: CGPoint(x: 100, y: 100)),
            Map(position: CGPoint(x: 200, y: 200)),
            Map(position: CGPoint(x: 300, y: 300)),
        ]
        let keys = dungeon.addMaps(maps)
        let removed = dungeon.removeMaps([keys[0], keys[2]])
        #expect(removed == [maps[0], maps[2]])

        #expect(dungeon.maps.count == 1)
        #expect(dungeon.maps[keys[1]] != nil)
    }

    @Test
    func `removeMaps(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.removeMaps(keys)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Maps")
    }

    @Test
    func `removeMaps(_:actionName:) registers undo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.removeMaps(keys, actionName: "Remove Castle")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Castle")
    }

    @Test
    func `removeMaps(_:) undo restores map`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.removeMaps(keys)
        undoManager.undo()
        #expect(dungeon.maps[keys[0]] != nil)
    }

    @Test
    func `removeMap(_:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.removeMaps(keys)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Maps")
    }

    @Test
    func `removeMap(_:actionName:) undo registers redo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.removeMaps(keys, actionName: "Remove Castle")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Castle")
    }

    @Test
    func `removeMap(_:) redo removes map again`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.removeMaps(keys)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps.isEmpty)
    }
}

@MainActor
struct DungeonSetMapTests {
    @Test
    func `setMap(_:grid:) sets map grid`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: CGPoint(x: 100, y: 100)),
        ]
        let keys = dungeon.addMaps(maps)
        let oldMap = dungeon.setMap(keys[0],
                                    grid: CGRect(origin: CGPoint(x: 100, y: 150),
                                                 size: .square(75)))
        #expect(oldMap == maps[0])

        #expect(dungeon.maps[keys[0]]?.grid == CGRect(origin: CGPoint(x: 100, y: 150),
                                                      size: .square(75)))
    }

    @Test
    func `setMap(_:grid:) updates map grid`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: CGPoint(x: 100, y: 100),
                grid: CGRect(origin: CGPoint(x: 100, y: 150),
                             size: .square(75))),
        ]
        let keys = dungeon.addMaps(maps)
        let oldMap = dungeon.setMap(keys[0],
                                    grid: CGRect(origin: CGPoint(x: 150, y: 100),
                                                 size: .square(50)))
        #expect(oldMap == maps[0])

        #expect(dungeon.maps[keys[0]]?.grid == CGRect(origin: CGPoint(x: 150, y: 100),
                                                      size: .square(50)))
    }

    @Test
    func `setMap(_:grid:) removes map grid`() {
        let dungeon = Dungeon()
        let maps = [
            Map(position: CGPoint(x: 100, y: 100),
                grid: CGRect(origin: CGPoint(x: 100, y: 150),
                             size: .square(75))),
        ]
        let keys = dungeon.addMaps(maps)
        let oldMap = dungeon.setMap(keys[0], grid: nil)
        #expect(oldMap == maps[0])

        #expect(dungeon.maps[keys[0]]?.grid == nil)
    }

    @Test
    func `setMap(_:grid:) does nothing when map is not in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.setMap(Dungeon.Key(),
                               grid: CGRect(origin: CGPoint(x: 100, y: 150),
                                            size: .square(75))) == nil)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `setMap(_:grid:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.setMap(keys[0], grid: CGRect(origin: CGPoint(x: 100, y: 150),
                                             size: .square(75)))
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Grid")
    }

    @Test
    func `setMap(_:grid:) undo restores original grid`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(position: CGPoint(x: 100, y: 100),
                    grid: CGRect(origin: CGPoint(x: 100, y: 150),
                                 size: .square(75))),
            ])
        }

        let oldMap = dungeon.setMap(keys[0],
                                    grid: CGRect(origin: CGPoint(x: 150, y: 100),
                                                 size: .square(50)))
        undoManager.undo()
        #expect(dungeon.maps[keys[0]]?.grid == oldMap?.grid)
    }

    @Test
    func `setMap(_:grid:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([Map()])
        }

        dungeon.setMap(keys[0], grid: CGRect(origin: CGPoint(x: 100, y: 150),
                                             size: .square(75)))
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Grid")
    }

    @Test
    func `setMap(_:grid:) redo restores grid`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(position: CGPoint(x: 100, y: 100),
                    grid: CGRect(origin: CGPoint(x: 100, y: 150),
                                 size: .square(75))),
            ])
        }

        dungeon.setMap(keys[0], grid: CGRect(origin: CGPoint(x: 150, y: 100),
                                             size: .square(50)))
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[keys[0]]?.grid == CGRect(origin: CGPoint(x: 150, y: 100),
                                                      size: .square(50)))
    }
}
