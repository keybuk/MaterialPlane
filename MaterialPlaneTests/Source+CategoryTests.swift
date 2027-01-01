//
//  Source+CategoryTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct SourceCategoryTests {
    @Test(arguments: [
        (Source.Kind.adventure(.supplement), Source.Category.adventures),
        (Source.Kind.book(.core), Source.Category.books),
        (Source.Kind.book(.supplement), Source.Category.books),
        (Source.Kind.other, Source.Category.other),
    ])
    func `category is books, adventures or other by the kind of the source`(
        kind: Source.Kind,
        category: Source.Category,
    ) {
        let source = Source(name: "Source", identifier: "S", kind: kind)
        #expect(source.category == category)
    }

    @Test
    func `allCases are in the order they are offered`() {
        #expect(Source.Category.allCases == [.books, .adventures, .other])
    }

    @Test(arguments: [
        (Source.Category.adventures, "Adventures"),
        (Source.Category.books, "Books"),
        (Source.Category.other, "Other"),
    ])
    func `name(locale:) names the category`(category: Source.Category, name: String) {
        #expect(category.name(locale: Locale(identifier: "en_US")) == name)
    }
}
