//
//  Dungeon+KeyTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import Foundation
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonKeyTests {
    @Test
    func `nodeName contains only alphanumeric characters`() {
        let name = Dungeon.Key().nodeName
        #expect(name.rangeOfCharacter(from: CharacterSet.alphanumerics.inverted) == nil)
    }

    @Test
    func `nodeName is lowercased`() {
        let name = Dungeon.Key().nodeName
        #expect(name == name.lowercased())
    }
}
