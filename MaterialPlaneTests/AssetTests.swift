//
//  AssetTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct AssetEquatableTests {
    @Test
    func `assets with the same filename are equal`() {
        #expect(Asset.filename("Goblin.webp") == Asset.filename("Goblin.webp"))
    }

    @Test
    func `assets with different filenames are not equal`() {
        #expect(Asset.filename("Goblin.webp") != Asset.filename("Goblin~2.webp"))
    }

    @Test
    func `assets with the same URL are equal`() {
        let url = URL(filePath: "/tmp/MF/Goblin.webp")

        #expect(Asset.url(url) == Asset.url(url))
    }

    @Test
    func `assets with different URLs are not equal`() {
        let asset = Asset.url(URL(filePath: "/tmp/MF/Goblin.webp"))
        let otherAsset = Asset.url(URL(filePath: "/tmp/XMF/Goblin.webp"))

        #expect(asset.name == otherAsset.name)
        #expect(asset != otherAsset)
    }

    @Test
    func `assets with a filename and a URL are not equal`() {
        #expect(Asset.filename("Goblin.webp") != Asset.url(URL(filePath: "/tmp/MF/Goblin.webp")))
    }
}

struct AssetNameAvoidingTests {
    @Test
    func `name(avoiding:) numbers from 2`() {
        #expect(Asset.filename("Goblin.webp").name(avoiding: ["goblin.webp"]) == "Goblin~2.webp")
    }

    @Test
    func `name(avoiding:) numbers a name without a path extension`() {
        #expect(Asset.filename("Goblin").name(avoiding: ["goblin"]) == "Goblin~2")
    }

    @Test
    func `name(avoiding:) numbers the preferred name`() {
        #expect(Asset.url(URL(filePath: "/tmp/Goblin~7.webp")).name(avoiding: []) == "Goblin~2.webp")
    }

    @Test
    func `name(avoiding:) uses the lowest number that isn't used`() {
        let usedNames: Set = ["goblin.webp", "goblin~2.webp", "goblin~3.webp", "goblin~5.webp"]
        #expect(Asset.filename("Goblin.webp").name(avoiding: usedNames) == "Goblin~4.webp")
    }

    @Test
    func `name(avoiding:) ignores the case of the name`() {
        #expect(Asset.filename("GOBLIN.webp").name(avoiding: ["goblin~2.webp"]) == "GOBLIN~3.webp")
    }
}

struct AssetNameTests {
    @Test
    func `name is the filename`() {
        #expect(Asset.filename("Goblin~2.webp").name == "Goblin~2.webp")
    }

    @Test
    func `name is the last component of the URL`() {
        #expect(Asset.url(URL(filePath: "/tmp/MF/Goblin.webp")).name == "Goblin.webp")
    }
}

struct AssetPreferredNameTests {
    @Test(arguments: [
        ("Goblin.webp", "Goblin.webp"),
        ("Goblin", "Goblin"),
        ("Goblin~2.webp", "Goblin.webp"),
        ("Goblin~12.webp", "Goblin.webp"),
        ("Goblin~2", "Goblin"),
        // Only a number at the end of the name is numbering.
        ("Goblin 2.webp", "Goblin 2.webp"),
        ("Goblin~Boss.webp", "Goblin~Boss.webp"),
        ("Goblin~2~3.webp", "Goblin~2.webp"),
        ("Goblin~.webp", "Goblin~.webp"),
        ("~2.webp", "~2.webp"),
        ("map-03.02-temple.webp", "map-03.02-temple.webp"),
        ("map-03.02-temple~2.webp", "map-03.02-temple.webp"),
        (".hidden~2", ".hidden"),
        // Numbering by FileWrapper in older documents.
        ("1__#$!@%!#__Goblin.webp", "Goblin.webp"),
        ("12__#$!@%!#__Goblin~2.webp", "Goblin.webp"),
        ("x__#$!@%!#__Goblin.webp", "x__#$!@%!#__Goblin.webp"),
        ("__#$!@%!#__Goblin.webp", "__#$!@%!#__Goblin.webp"),
    ])
    func `preferredName removes the number from a filename`(filename: String, expected: String) {
        #expect(Asset.filename(filename).preferredName == expected)
    }

    @Test
    func `preferredName removes the number from the last component of a URL`() {
        #expect(Asset.url(URL(filePath: "/tmp/MF/Goblin~2.webp")).preferredName == "Goblin.webp")
    }
}

struct AssetURLTests {
    @Test
    func `url is nil for a file in a document`() {
        #expect(Asset.filename("Goblin.webp").url == nil)
    }

    @Test
    func `url is the URL of a file`() {
        let url = URL(filePath: "/tmp/Goblin.webp")
        #expect(Asset.url(url).url == url)
    }
}
