//
//  Bestiary+PreviewContentTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import Testing
@testable import MaterialPlane

struct BestiaryPreviewContentTests {
    @Test
    func `previews match the bestiary index`() {
        let index = Index(previewContentPath: Bestiary.jsonIndexPath)
        #expect(Set(Bestiary.previews.keys) == Set(index.entries.keys))
    }

    @Test
    func `previews hold creatures from their source`() {
        for (source, bestiary) in Bestiary.previews {
            #expect(!bestiary.creature.isEmpty, "\(source) has no creatures")
            #expect(bestiary.creature.allSatisfy { $0.source == source })
        }
    }
}
