//
//  Spell+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition

extension Spell {
    /// Spells in the preview content, sorted by name and then source.
    static let previews: [Spell] = Spells.previews.values
        .flatMap(\.spells)
        .sorted { ($0.name, $0.source) < ($1.name, $1.source) }

    /// Returns the spell in the preview content with the given name and source.
    /// - Parameters:
    ///   - name: Name of the spell.
    ///   - source: Source of the spell, e.g. `"XTH"` or `"TH"`.
    /// - Returns: Spell parsed from the preview content.
    static func preview(_ name: String, source: String) -> Spell {
        guard let spell = previews.first(where: { $0.name == name && $0.source == source }) else {
            preconditionFailure("\(name) (\(source)) isn't in the preview content")
        }
        return spell
    }
}
