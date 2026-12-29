//
//  MapIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct MapIndexTests {
    /// Map for the Dungeon Master, with a grid of squares.
    static let map = Entry.Image(
        id: "00a",
        href: .path("adventure/LMoP/Cragmaw Hideout.webp"),
        title: "Map 1.1: Cragmaw Hideout",
        imageType: .map,
        grid: Entry.Image.Grid(type: .square, size: 70, offsetX: 8, offsetY: 12),
        width: 2800,
        height: 2100,
    )

    /// Players' version of the same map.
    static let playerMap = Entry.Image(
        href: .path("adventure/LMoP/Cragmaw Hideout (Player).webp"),
        title: "Map 1.1: Cragmaw Hideout (Player Version)",
        imageType: .mapPlayer,
        mapParent: Entry.Image.MapParent(id: "00a"),
        width: 2800,
        height: 2100,
    )

    @Test
    func `init copies the keys of the map`() throws {
        let mapIndex = try MapIndex(Self.map, chapter: 1, corpusIdentifier: "LMoP")
        #expect(mapIndex.corpusIdentifier == "LMoP")
        #expect(mapIndex.chapter == 1)
        #expect(mapIndex.identifier == "00a")
        #expect(mapIndex.title == "Map 1.1: Cragmaw Hideout")
        #expect(mapIndex.width == 2800)
        #expect(mapIndex.height == 2100)
        #expect(!mapIndex.isPlayerVersion)
        #expect(mapIndex.parentIdentifier == nil)
    }

    @Test
    func `init copies the map that a players' version is of`() throws {
        let mapIndex = try MapIndex(Self.playerMap, chapter: 1, corpusIdentifier: "LMoP")
        #expect(mapIndex.identifier == nil)
        #expect(mapIndex.isPlayerVersion)
        #expect(mapIndex.parentIdentifier == "00a")
    }

    @Test
    func `image is the image it was created for`() throws {
        let mapIndex = try MapIndex(Self.map, chapter: 1, corpusIdentifier: "LMoP")
        #expect(try mapIndex.image == Self.map)
    }
}
