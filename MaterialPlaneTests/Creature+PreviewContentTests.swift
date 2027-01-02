//
//  Creature+PreviewContentTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import Testing
@testable import MaterialPlane

struct CreaturePreviewContentTests {
    @Test
    func `previews come from every bestiary`() {
        let count = Bestiary.previews.values.reduce(0) { $0 + $1.creatures.count }
        #expect(Creature.previews.count == count)
    }

    @Test
    func `previews are sorted by name then source`() {
        for (a, b) in zip(Creature.previews, Creature.previews.dropFirst()) {
            #expect((a.name, a.source) <= (b.name, b.source))
        }
    }

    @Test(arguments: [
        ("Adult Red Tape Dragon", "XMF", Edition.modern),
        ("Adult Red Tape Dragon", "MF", Edition.legacy),
    ])
    func `preview looks up by name and source`(name: String, source: String, edition: Edition) {
        let creature = Creature.preview(name, source: source)
        #expect(creature.name == name)
        #expect(creature.source == source)
        #expect(creature.edition == edition)
    }
}
