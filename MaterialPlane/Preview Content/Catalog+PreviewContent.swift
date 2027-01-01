//
//  Catalog+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import Foundation

extension Catalog {
    /// Catalog of the preview content, which offers its own source and the core rulebooks of both editions.
    ///
    /// The preview content's own source, `$MP`, copies creatures from the Monster Manual (2014), so it requires it.
    /// Only the files of the preview content can be read, so importing any other source finds nothing.
    static let preview = Catalog(
        editions: [
            "$MP": .legacy,
            "CoS": .legacy,
            "DMG": .legacy,
            "ERLW": .legacy,
            "MM": .legacy,
            "PHB": .legacy,
            "XMM": .modern,
            "XPHB": .modern,
        ],
        origin: .folder(.previewContent),
        sources: [
            Source(
                name: "Player's Handbook (2014)",
                identifier: "PHB",
                kind: .book(.core),
                edition: .legacy,
                counts: [.class: 12, .feat: 42, .item: 289, .spell: 361],
            ),
            Source(
                name: "Monster Manual (2014)",
                identifier: "MM",
                kind: .book(.core),
                edition: .legacy,
                counts: [.creature: 452],
            ),
            Source(
                name: "Dungeon Master's Guide (2014)",
                identifier: "DMG",
                kind: .book(.core),
                edition: .legacy,
                counts: [.creature: 18, .item: 559],
            ),
            Source(
                name: "Material Plane Previews",
                identifier: "$MP",
                kind: .book(.supplement),
                edition: .legacy,
                cover: .path("covers/$MP.webp"),
                counts: [.creature: 1],
            ),
            Source(
                name: "Player's Handbook (2024)",
                identifier: "XPHB",
                kind: .book(.core),
                counts: [.class: 12, .feat: 75, .item: 223, .spell: 409],
            ),
            Source(
                name: "Monster Manual (2025)",
                identifier: "XMM",
                kind: .book(.core),
                counts: [.creature: 503, .item: 2],
            ),
            Source(
                name: "Eberron: Rising from the Last War",
                identifier: "ERLW",
                kind: .book(.setting),
                counts: [.creature: 38, .item: 59, .species: 16],
            ),
            Source(
                name: "Curse of Strahd",
                identifier: "CoS",
                kind: .adventure(.supplement),
                counts: [.creature: 34, .item: 13],
            ),

        ],
    )
}
