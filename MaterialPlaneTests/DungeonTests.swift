//
//  DungeonTests.swift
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
struct DungeonInitTests {
    @Test
    func `init() sets default gridSize`() {
        let dungeon = Dungeon()
        #expect(dungeon.gridSize == .square(50))
    }

    @Test
    func `init() sets default cameras`() {
        let dungeon = Dungeon()
        #expect(dungeon.camera[.dungeonMaster] == Camera())
        #expect(dungeon.camera[.player] == Camera())
    }

    @Test
    func `init() sets empty maps, tokens and selection`() {
        let dungeon = Dungeon()
        #expect(dungeon.maps.isEmpty)
        #expect(dungeon.tokens.isEmpty)
        #expect(dungeon.selection.isEmpty)
    }
}
