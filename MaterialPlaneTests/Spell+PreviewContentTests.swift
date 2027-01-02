//
//  Spell+PreviewContentTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import Testing
@testable import MaterialPlane

struct SpellPreviewContentTests {
    @Test
    func `previews come from every file of spells`() {
        let count = Spells.previews.values.reduce(0) { $0 + $1.spells.count }
        #expect(Spell.previews.count == count)
    }

    @Test
    func `previews are sorted by name then source`() {
        for (a, b) in zip(Spell.previews, Spell.previews.dropFirst()) {
            #expect((a.name, a.source) <= (b.name, b.source))
        }
    }

    @Test(arguments: [
        ("Eviction Notice", "XTH", Edition.modern),
        ("Eviction Notice", "TH", Edition.legacy),
    ])
    func `preview looks up by name and source`(name: String, source: String, edition: Edition) {
        let spell = Spell.preview(name, source: source)
        #expect(spell.name == name)
        #expect(spell.source == source)
        #expect(spell.edition == edition)
    }
}
