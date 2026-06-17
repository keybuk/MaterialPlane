//
//  CreatureTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/20/26.
//

import AppKit
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

#if FIXME
struct AlignmentStringTests {
    @Test
    func `description includes alignment`() {
        let alignment = Alignment.alignment(.chaoticGood)
        #expect(String(describing: alignment) == "chaotic good")
    }

    @Test
    func `description includes chance`() {
        let alignment = Alignment.alignment(.chaoticGood, chance: 75)
        #expect(String(describing: alignment) == "chaotic good (75%)")
    }

    @Test
    func `description includes note`() {
        let alignment = Alignment.alignment(.chaoticEvil, note: "when tired")
        #expect(String(describing: alignment) == "chaotic evil (when tired)")
    }

    @Test
    func `description includes chance and note`() {
        let alignment = Alignment.alignment(.chaoticGood, chance: 25, note: "when tired")
        #expect(String(describing: alignment) == "chaotic good (25%) (when tired)")
    }

    @Test
    func `description is special`() {
        let alignment = Alignment.special("chaotic sleepy")
        #expect(String(describing: alignment) == "chaotic sleepy")
    }
}

struct ArmorClassStringTests {
    @Test
    func `description is ac`() {
        let armorClass = ArmorClass.ac(14)
        #expect(String(describing: armorClass) == "14")
    }

    @Test
    func `description includes from in parens`() {
        let armorClass = ArmorClass.ac(14, from: ["natural armor"])
        #expect(String(describing: armorClass) == "14 (natural armor)")
    }

    @Test
    func `description includes multiple from`() {
        let armorClass = ArmorClass.ac(14,
                                       from: [
                                           "natural armor",
                                           "intellect fortress",
                                       ])
        #expect(String(describing: armorClass) == "14 (natural armor, intellect fortress)")
    }

    @Test
    func `description includes condition`() {
        let armorClass = ArmorClass.ac(14, condition: "cold form only")
        #expect(String(describing: armorClass) == "14 cold form only")
    }

    @Test
    func `description includes from and condition`() {
        let armorClass = ArmorClass.ac(14,
                                       from: ["natural armor"],
                                       condition: "in bear form")
        #expect(String(describing: armorClass) == "14 (natural armor) in bear form")
    }

    @Test
    func `description with condition and braces`() {
        let armorClass = ArmorClass.ac(14,
                                       condition: "cold form only",
                                       inBraces: true)
        #expect(String(describing: armorClass) == "(14 cold form only)")
    }

    @Test
    func `description is special`() {
        let armorClass = ArmorClass.special("11 + the spell's level")
        #expect(String(describing: armorClass) == "11 + the spell's level")
    }
}

struct CreatureAlignmentStringTests {
    @Test
    func `alignmentDescription returns capitalized alignment`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            alignment: [.chaoticEvil],
        )
        #expect(creature.alignmentDescription == "Chaotic Evil")
    }

    @Test
    func `alignmentDescription includes alignmentPrefix`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            alignment: [.chaoticEvil],
            alignmentPrefix: "typically ",
        )
        #expect(creature.alignmentDescription == "typically Chaotic Evil")
    }

    @Test
    func `alignmentDescription concatenates alignments`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            alignment: [
                .alignment(.chaoticEvil, chance: 75),
                .alignment(.chaoticGood, chance: 25),
            ],
        )
        #expect(creature.alignmentDescription == "Chaotic Evil (75%) or Chaotic Good (25%)")
    }

    @Test
    func `alignmentDescription returns empty string`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            alignment: [],
        )
        #expect(creature.alignmentDescription == "")
    }
}

struct CreatureArmorClassStringTests {
    @Test
    func `armorClassDescription returns single ac`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            armorClass: [.ac(14)],
        )
        #expect(creature.armorClassDescription == "14")
    }

    @Test
    func `armorClassDescription returns mutliple ac`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            armorClass: [
                .ac(14),
                .ac(17, condition: "when cold"),
            ],
        )
        #expect(creature.armorClassDescription == "14, 17 when cold")
    }

    @Test
    func `armorClassDescription includes parenthesized ac parts without comma`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            armorClass: [
                .ac(14),
                .ac(17, condition: "when cold", inBraces: true),
            ],
        )
        #expect(creature.armorClassDescription == "14 (17 when cold)")
    }

    @Test
    func `armorClassDescription coalesces parenthesized parts`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
            armorClass: [
                .ac(17, from: ["natural armor"]),
                .ac(20, condition: "in bear form", inBraces: true),
            ],
        )
        #expect(creature.armorClassDescription == "17 (natural armor; 20 in bear form)")
    }
}

struct CreatureGridSquaresTests {
    private func `gridSquares returns size`() {
        let creature = Creature(
            name: "Large Monster",
            source: "XMM",
            size: [.large],
            type: .monstrosity,
        )
        #expect(creature.gridSquares == 2)
    }

    @Test
    func `gridSquares returns 1 when no size`() {
        let creature = Creature(
            name: "Sizeless Monster",
            source: "XMM",
            type: .monstrosity,
        )
        #expect(creature.gridSquares == 1)
    }

    @Test
    func `gridSquares returns largest size`() {
        let creature = Creature(
            name: "Growing Monster",
            source: "XMM",
            size: [.large, .huge, .gargantuan],
            type: .monstrosity,
        )
        #expect(creature.gridSquares == 4)
    }
}

struct CreatureTheShortNameTests {
    @Test
    func `theShortName returns creature name lowercased with definite article`() {
        let creature = Creature(
            name: "Blink Dog",
            source: "XMM",
            size: [.medium],
            type: .fey,
        )
        #expect(creature.theShortName == "the blink dog")
    }

    @Test
    func `theShortName removes name suffix after comma`() {
        let creature = Creature(
            name: "Rakdos Performer, Fire Eater",
            source: "GGR",
            size: [.medium],
            type: .humanoid,
        )
        #expect(creature.theShortName == "the rakdos performer")
    }

    @Test
    func `theShortName uses named creature's capitalized first name`() {
        let creature = Creature(
            name: "Strahd von Zarovich",
            source: "CoS",
            size: [.medium],
            type: .undead,
            isNamedCreature: true,
        )
        #expect(creature.theShortName == "Strahd")
    }

    @Test
    func `theShortName removes dragon age and color`() {
        let creature = Creature(
            name: "Adult Red Dragon",
            source: "XMM",
            size: [.large],
            type: .dragon,
        )
        #expect(creature.theShortName == "the dragon")
    }

    @Test
    func `theShortName removes dracolich age and color`() {
        let creature = Creature(
            name: "Adult Red Dracolich",
            source: "XMM",
            size: [.large],
            type: .undead,
        )
        #expect(creature.theShortName == "the dracolich")
    }

    @Test
    func `theShortName doesn't remove unknown dragon age`() {
        let creature = Creature(
            name: "Geriatric Red Dragon",
            source: "XMM",
            size: [.large],
            type: .dragon,
        )
        #expect(creature.theShortName == "the geriatric red dragon")
    }

    @Test
    func `theShortName uses capitalized full name of named creature`() {
        let creature = Creature(
            name: "Big Momma",
            shortName: .name,
            source: "LoX",
            size: [.medium],
            type: .humanoid,
            isNamedCreature: true,
        )
        #expect(creature.theShortName == "Big Momma")
    }

    @Test
    func `theShortName uses lowercased full name with definite article for unnamed creature`() {
        let creature = Creature(
            name: "Great Worm, Destroyer of Worlds",
            shortName: .name,
            source: "Dune",
            size: [.gargantuan],
            type: .monstrosity,
        )
        #expect(creature.theShortName == "the great worm, destroyer of worlds")
    }

    @Test
    func `theShortName uses lowercased custom name with definite article for unnamed creature`() {
        let creature = Creature(
            name: "Sand Eater, Purple Worm",
            shortName: .custom("Worm"),
            source: "AWM",
            size: [.gargantuan],
            type: .monstrosity,
        )
        #expect(creature.theShortName == "the worm")
    }

    @Test
    func `theShortName uses capitalized custom name for named creature`() {
        let creature = Creature(
            name: "Great Kroom, Purple Worm",
            shortName: .custom("Great Kroom"),
            source: "AWM",
            size: [.gargantuan],
            type: .monstrosity,
            isNamedCreature: true,
        )
        #expect(creature.theShortName == "Great Kroom")
    }

    @Test
    func `theShortName sets shortName to name if exact match`() {
        var creature = Creature(
            name: "Blink Dog",
            source: "XMM",
            size: [.medium],
            type: .fey,
        )
        creature.theShortName = creature.name
        #expect(creature.shortName == .name)
    }

    @Test
    func `theShortName sets shortName to custom`() {
        var creature = Creature(
            name: "Blink Dog",
            source: "XMM",
            size: [.medium],
            type: .fey,
        )
        creature.theShortName = "dog"
        #expect(creature.shortName == .custom("dog"))
    }

    @Test
    func `theShortName sets shortName to nil for empty string`() {
        var creature = Creature(
            name: "Blink Dog",
            shortName: .custom("dog"),
            source: "XMM",
            size: [.medium],
            type: .fey,
        )
        creature.theShortName = ""
        #expect(creature.shortName == nil)
    }
}

struct CreatureLevelStringTests {
    @Test
    func `levelDescription returns ordinal level`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            level: 9,
            size: [.medium],
            type: .monstrosity,
        )
        #expect(creature.levelDescription == "9th-level")
    }

    @Test
    func `levelDescription returns empty string`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
        )
        #expect(creature.levelDescription == "")
    }
}

struct CreatureSizeStringTests {
    @Test
    func `sizeDescription returns capitalized size`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            type: .monstrosity,
        )
        #expect(creature.sizeDescription == "Medium")
    }

    @Test
    func `sizeDescription includes sizeNote`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.medium],
            sizeNote: "when asleep",
            type: .monstrosity,
        )
        #expect(creature.sizeDescription == "Medium when asleep")
    }

    @Test
    func `sizeDescription returns sizes in descending order`() {
        let creature = Creature(
            name: "Monster",
            source: "XMM",
            size: [.large, .medium],
            type: .monstrosity,
        )
        #expect(creature.sizeDescription == "Large or Medium")
    }
}

struct CreatureTokenURLTests {
    @Test
    func `tokenURL is set for a Creature with a tokenPath`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
            hasToken: true,
        )
        try #require(creature.tokenPath != nil)

        let tokenURL = creature.tokenURL
        #expect(tokenURL != nil)
        #expect(tokenURL?.isDescendant(of: URL.applicationSupportDirectory) == true)
    }

    @Test
    func `tokenURL is nil for a Creature without a tokenPath`() {
        let creature = Creature(
            name: "Goblin Archer",
            source: "TEST",
        )
        #expect(creature.tokenPath == nil)
        #expect(creature.tokenURL == nil)
    }
}

struct CreatureTokenImageTests {
    @Test
    func `tokenImage returns image at tokenPath`() throws {
        // Tests run in parallel, so use a unique source here otherwise the token existing changes other tests.
        let creature = Creature(
            name: "Goblin Warrior",
            source: UUID().uuidString,
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"], to: tokenURL)

        #expect(creature.tokenImage.size == CGSize.square(1024))
    }

    @Test
    func `tokenImage returns default image if file is missing`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        #expect(creature.tokenImage.size == NSImage(resource: .token).size)
    }

    @Test
    func `tokenImage returns default image if no tokenPath`() {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)
        #expect(creature.tokenImage.size == NSImage(resource: .token).size)
    }
}

struct CreatureTokenFileWrapperTests {
    @Test
    func `tokenFileWrapper returns wrapper for image at tokenPath`() throws {
        // Tests run in parallel, so use a unique source here otherwise the token existing changes other tests.
        let creature = Creature(
            name: "Goblin Warrior",
            source: UUID().uuidString,
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"], to: tokenURL)

        let fileWrapper = creature.tokenFileWrapper
        #expect(fileWrapper.isRegularFile)
        #expect(fileWrapper.preferredFilename == "Goblin Warrior.webp")
        #expect(fileWrapper.filename == fileWrapper.preferredFilename)
        #expect(!fileWrapper.fileAttributes.isEmpty)
        #expect(fileWrapper.regularFileContents != nil)
    }

    @Test
    func `tokenFileWrapper returns wrapper for default image if file is missing`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        let fileWrapper = creature.tokenFileWrapper
        #expect(fileWrapper.filename == nil)
        #expect(fileWrapper.preferredFilename == "Goblin Warrior.png")
        #expect(fileWrapper.regularFileContents != nil)
    }

    @Test
    func `tokenFileWrapper returns wrapper for default image if no tokenPath`() {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)

        let fileWrapper = creature.tokenFileWrapper
        #expect(fileWrapper.filename == nil)
        #expect(fileWrapper.preferredFilename == "Goblin Warrior.png")
        #expect(fileWrapper.regularFileContents != nil)
    }

//    @Test
//    func `tokenFileWrapper returns wrapper with generic name if no name`() {
//        let creature = Creature()
//        #expect(creature.tokenURL == nil)
//
//        let fileWrapper = creature.tokenFileWrapper
//        #expect(fileWrapper.filename == nil)
//        #expect(fileWrapper.preferredFilename == "Token.png")
//        #expect(fileWrapper.regularFileContents != nil)
//    }
}

struct CreatureTypeStringTests {
    @Test(arguments: CreatureType.allCases)
    func `description is rawValue`(creatureType: CreatureType) {
        #expect(String(describing: creatureType) == creatureType.rawValue)
    }

    private func `description is rawValue for unknown`() throws {
        let creatureType = CreatureType(rawValue: "dolphin")
        #expect(String(describing: creatureType) == creatureType.rawValue)
    }

    @Test(arguments: CreatureType.allCases.filter { ![.fey, .undead, .monstrosity].contains($0) })
    func `pluralDescription for simple cases`(creatureType: CreatureType) {
        #expect(creatureType.pluralDescription == "\(creatureType)s")
    }

    @Test(arguments: [CreatureType.fey, CreatureType.undead])
    func `pluralDescription for plural types`(creatureType: CreatureType) {
        #expect(creatureType.pluralDescription == "\(creatureType)")
    }

    private func `pluralDescription for monstrosity`() throws {
        #expect(CreatureType.monstrosity.pluralDescription == "monstrosities")
    }

    private func `pluralDescription for unknown type`() throws {
        #expect(CreatureType(rawValue: "dolphin").pluralDescription == "dolphin")
    }
}

struct CreatureTypeStringTests {
    @Test
    func `description returns capitalized type`() {
        let creatureType = CreatureType([.monstrosity])
        #expect(String(describing: creatureType) == "Monstrosity")
    }

    @Test
    func `description returns concatenated types`() {
        let creatureType = CreatureType([.aberration, .monstrosity])
        #expect(String(describing: creatureType) == "Aberration or Monstrosity")
    }

    @Test
    func `description includes tags`() {
        let creatureType = CreatureType([.humanoid],
                                        tags: [Tag("Elf")])
        #expect(String(describing: creatureType) == "Humanoid (Elf)")
    }

    @Test
    func `description includes type note`() {
        let creatureType = CreatureType([.monstrosity],
                                        note: "before coffee")
        #expect(String(describing: creatureType) == "Monstrosity before coffee")
    }

    @Test
    func `description returns swarm size with plural type`() {
        let creatureType = CreatureType([.monstrosity],
                                        swarmSize: .tiny)
        #expect(String(describing: creatureType) == "swarm of Tiny Monstrosities")
    }

    @Test
    func `description returns empty string`() {
        let creatureType = CreatureType([])
        #expect(String(describing: creatureType) == "")
    }

    @Test
    func `sidekickDescription returns sidekick type`() {
        let creatureType = CreatureType([.humanoid],
                                        sidekickType: .spellcaster)
        #expect(creatureType.sidekickDescription == "spellcaster")
    }

    @Test
    func `sidekickDescription includes capitalized sidekick tags`() {
        let creatureType = CreatureType([.humanoid],
                                        sidekickType: .spellcaster,
                                        sidekickTags: [Tag("wizard")])
        #expect(creatureType.sidekickDescription == "spellcaster (Wizard)")
    }

    @Test
    func `sidekickDescription returns empty string if hidden`() {
        let creatureType = CreatureType([.humanoid],
                                        sidekickType: .spellcaster,
                                        isSidekickHidden: true)
        #expect(creatureType.sidekickDescription == "")
    }

    @Test
    func `sidekickDescription returns empty string`() {
        let creatureType = CreatureType([.humanoid])
        #expect(creatureType.sidekickDescription == "")
    }
}
#endif

struct SizeGridSquaresTests {
    static let expectedValues = [
        (Size.fine, 1),
        (Size.diminutive, 1),
        (Size.tiny, 1),
        (Size.small, 1),
        (Size.medium, 1),
        (Size.large, 2),
        (Size.huge, 3),
        (Size.gargantuan, 4),
        (Size.colossal, 4),
        (Size.varies, 1),
    ]

    @Test(arguments: expectedValues)
    func `gridSquares has expected value`(size: Size, expectedValue: Int) {
        #expect(size.gridSquares == expectedValue)
    }
}
