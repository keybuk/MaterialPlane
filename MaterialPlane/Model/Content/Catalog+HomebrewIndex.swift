//
//  Catalog+HomebrewIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition

extension Catalog {
    /// Initialize from the index of a Homebrew repository.
    ///
    /// Every source identifier of every file is offered as a source. One is an adventure or a book when the index
    /// lists it as either, and takes its name from there; otherwise it has the name of its file when it is that file's
    /// only source, and is known by its identifier when it isn't. The index can't say how much of each kind of
    /// content a source holds, and Homebrew has no version.
    /// - Parameters:
    ///   - origin: Where the index was read from.
    ///   - homebrewIndex: Index of the files of the repository.
    init(origin: Origin, homebrewIndex: HomebrewIndex) {
        let publications = Dictionary(
            homebrewIndex.publications.sorted { $0.id < $1.id }.map { ($0.source, $0) },
            uniquingKeysWith: { first, _ in first },
        )

        self.origin = origin
        sources = homebrewIndex.files.sorted { $0.key < $1.key }.flatMap { path, file in
            file.sources.sorted().map { identifier in
                let name = if let publication = publications[identifier] {
                    publication.name
                } else if file.sources.count == 1, let name = file.names.first {
                    name
                } else {
                    identifier
                }

                let kind: Source.Kind = switch (
                    publications[identifier] != nil,
                    file.entities.contains(.adventure),
                    file.entities.contains(.book),
                ) {
                case (true, true, _): .adventure(.homebrew)
                case (true, false, true): .book(.homebrew)
                default: .other
                }

                return Source(name: name, identifier: identifier, kind: kind, published: file.published, path: path)
            }
        }
        version = nil
    }
}
