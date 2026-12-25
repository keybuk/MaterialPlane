//
//  HomebrewIndex+Data.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

extension HomebrewIndex {
    /// Initialize from the data of the five indexes.
    /// - Parameters:
    ///   - adventureBookIDs: Data of the file at ``adventureBookIDsJSONPath``.
    ///   - meta: Data of the file at ``metaJSONPath``.
    ///   - props: Data of the file at ``propsJSONPath``.
    ///   - sources: Data of the file at ``sourcesJSONPath``.
    ///   - timestamps: Data of the file at ``timestampsJSONPath``.
    /// - Throws: `DecodingError` when the data of any index is not valid.
    init(adventureBookIDs: Data, meta: Data, props: Data, sources: Data, timestamps: Data) throws {
        let decoder = JSONDecoder()

        // Sources each give the path of their file.
        let sources = try decoder.decode([String: String].self, from: sources)
        var files = sources.reduce(into: [String: File]()) { files, source in
            files[source.value, default: File()].sources.insert(source.key)
        }

        // Kinds of content each give the paths of the files that hold them.
        let props = try decoder.decode([String: [String: String]].self, from: props)
        for (prop, paths) in props {
            for path in paths.keys {
                files[path, default: File()].entities.insert(Entity(rawValue: prop))
            }
        }

        // Dates are in seconds since 1970, by the path of the file.
        let timestamps = try decoder.decode([String: [String: Int]].self, from: timestamps)
        for (path, timestamps) in timestamps {
            files[path, default: File()].added = Date(timestamp: timestamps["a"])
            files[path, default: File()].modified = Date(timestamp: timestamps["m"])
            files[path, default: File()].published = Date(timestamp: timestamps["p"])
        }

        // Names are given by the name of a file without its directory, which no two files share.
        let meta = try decoder.decode([String: Meta].self, from: meta)
        for path in files.keys {
            if let name = path.split(separator: "/").last, let meta = meta[String(name)] {
                files[path]?.names = meta.names
            }
        }

        // Adventures and books are keyed by their identifier in lowercase, which they also hold as it is written.
        let publications = try decoder.decode([String: Publication].self, from: adventureBookIDs)

        self.files = files
        self.publications = Set(publications.values)
    }
}

/// Names of the sources of a file, from the index of names.
private struct Meta: Decodable {
    enum CodingKeys: String, CodingKey {
        case names = "n"
    }

    /// Names of the sources the file holds.
    var names: [String]
}

private extension Date {
    /// Initialize from a time in the index of dates.
    /// - Parameter timestamp: Seconds since 1970, with none or zero for a time that isn't known.
    init?(timestamp: Int?) {
        guard let timestamp, timestamp != 0 else { return nil }
        self.init(timeIntervalSince1970: TimeInterval(timestamp))
    }
}
