//
//  Source+SummaryTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct SourceSummaryTests {
    /// Locale that the expected text is written in.
    static let locale = Locale(identifier: "en_US")

    @Test
    func `summary(locale:) names the kinds the source has most of`() {
        let source = Source(
            name: "Player's Handbook",
            identifier: "XPHB",
            kind: .book(.core),
            counts: [.background: 16, .class: 12, .feat: 75, .item: 223, .spell: 409],
        )
        #expect(source.summary(locale: Self.locale) == "409 spells · 223 items · 75 feats")
    }

    @Test
    func `summary(locale:) puts kinds of the same number in the order they are listed`() {
        let source = Source(
            name: "Monster Manual",
            identifier: "XMM",
            kind: .book(.core),
            counts: [.creature: 3, .item: 3, .spell: 3, .trap: 3],
        )
        #expect(source.summary(locale: Self.locale) == "3 creatures · 3 spells · 3 items")
    }

    @Test
    func `summary(locale:) leaves out kinds that aren't summarized`() {
        let source = Source(
            name: "Player's Handbook",
            identifier: "XPHB",
            kind: .book(.core),
            counts: [.class: 12, .classFeature: 400, .skill: 18],
        )
        #expect(source.summary(locale: Self.locale) == "12 classes")
    }

    @Test
    func `summary(locale:) is empty for a source with no counts`() {
        let source = Source(name: "Player's Handbook", identifier: "XPHB", kind: .book(.core))
        #expect(source.summary(locale: Self.locale).isEmpty)
    }
}
