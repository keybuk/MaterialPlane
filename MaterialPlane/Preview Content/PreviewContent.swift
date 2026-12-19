//
//  PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import Foundation

/// Real 5etools data for use in Xcode Previews.
///
/// `5etools.bundle` contains a subset of the `data/` directory of the 5etools source archive, laid out exactly as in
/// the archive, so the path constants from FifthEdition such as `Bestiary.jsonIndexPath` can be used to find files
/// within it. The files are copied verbatim from 5etools, other than leaving out entries that aren't needed, so they
/// parse just as the real data does.
///
/// Use `Scripts/update-preview-content.py` to refresh the subset from a newer 5etools release, or to add more data.
///
/// `5etools.bundle` is a development asset, so it isn't included in archived builds of the app; these functions must
/// only be used from Previews.
enum PreviewContent {
    /// URL of the root of the 5etools data subset.
    static let url: URL = {
        guard let url = Bundle.main.url(forResource: "5etools", withExtension: "bundle") else {
            preconditionFailure("5etools.bundle is missing; PreviewContent can only be used in Previews")
        }
        return url
    }()

    /// Decode a 5etools data file.
    /// - Parameters:
    ///   - type: Type to decode.
    ///   - path: Relative path of the data file within the 5etools source archive.
    /// - Returns: Decoded data.
    static func decode<T: Decodable>(_: T.Type = T.self, from path: String) -> T {
        let fileURL = url.appending(path: path)
        do {
            return try T(from: Data(contentsOf: fileURL))
        } catch {
            preconditionFailure("\(path) could not be decoded as \(T.self): \(error)")
        }
    }

    /// Bestiaries in the subset, keyed by source.
    static let bestiaries: [String: Bestiary] = {
        let index = decode(Index.self, from: Bestiary.jsonIndexPath)
        return index.entries.mapValues { path in
            decode(Bestiary.self, from: "\(Bestiary.jsonBasePath)/\(path)")
        }
    }()

    /// Creatures in the subset, sorted by name and then source.
    static let creatures: [Creature] = bestiaries.values
        .flatMap(\.creature)
        .sorted { ($0.name, $0.source) < ($1.name, $1.source) }

    /// Returns the creature with the given name and source.
    /// - Parameters:
    ///   - name: Name of the creature.
    ///   - source: Source of the creature, e.g. `"XMM"` or `"MM"`.
    /// - Returns: `Creature` parsed from the subset.
    static func creature(_ name: String, source: String) -> Creature {
        guard let creature = creatures.first(where: { $0.name == name && $0.source == source }) else {
            preconditionFailure(
                "\(name) (\(source)) isn't in the preview data; add it with Scripts/update-preview-content.py",
            )
        }
        return creature
    }
}
