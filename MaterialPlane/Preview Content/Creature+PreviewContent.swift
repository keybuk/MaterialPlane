//
//  Creature+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition

extension Creature {
    /// Creatures in the preview content, sorted by name and then source.
    static let previews: [Creature] = Bestiary.previews.values
        .flatMap(\.creatures)
        .sorted { ($0.name, $0.source) < ($1.name, $1.source) }

    /// Returns the creature in the preview content with the given name and source.
    /// - Parameters:
    ///   - name: Name of the creature.
    ///   - source: Source of the creature, e.g. `"XMM"` or `"MM"`.
    /// - Returns: Creature parsed from the preview content.
    static func preview(_ name: String, source: String) -> Creature {
        guard let creature = previews.first(where: { $0.name == name && $0.source == source }) else {
            preconditionFailure(
                "\(name) (\(source)) isn't in the preview content; add it with Scripts/update-preview-content.py",
            )
        }
        return creature
    }
}
