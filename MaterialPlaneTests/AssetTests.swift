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
        let url = URL(filePath: "/tmp/MM/Goblin.webp")

        #expect(Asset.url(url) == Asset.url(url))
    }

    @Test
    func `assets with different URLs are not equal`() {
        let asset = Asset.url(URL(filePath: "/tmp/MM/Goblin.webp"))
        let otherAsset = Asset.url(URL(filePath: "/tmp/XMM/Goblin.webp"))

        #expect(asset.name == otherAsset.name)
        #expect(asset != otherAsset)
    }

    @Test
    func `assets with a filename and a URL are not equal`() {
        #expect(Asset.filename("Goblin.webp") != Asset.url(URL(filePath: "/tmp/MM/Goblin.webp")))
    }
}

struct AssetNameTests {
    @Test
    func `name is the filename`() {
        #expect(Asset.filename("Goblin~2.webp").name == "Goblin~2.webp")
    }

    @Test
    func `name is the last component of the URL`() {
        #expect(Asset.url(URL(filePath: "/tmp/MM/Goblin.webp")).name == "Goblin.webp")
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
        #expect(Asset.url(URL(filePath: "/tmp/MM/Goblin~2.webp")).preferredName == "Goblin.webp")
    }
}
