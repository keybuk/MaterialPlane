//
//  Spells+PreviewContentTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import Testing
@testable import MaterialPlane

struct SpellsPreviewContentTests {
    @Test
    func `previews match the spells index`() {
        let index = Index(previewContentPath: "data/spells/index.json")
        #expect(Set(Spells.previews.keys) == Set(index.entries.keys))
    }

    @Test
    func `previews hold spells from their source`() {
        for (source, spells) in Spells.previews {
            #expect(!spells.spells.isEmpty, "\(source) has no spells")
            #expect(spells.spells.allSatisfy { $0.source == source })
        }
    }
}
