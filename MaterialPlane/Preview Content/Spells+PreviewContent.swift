//
//  Spells+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import Foundation

extension Spells {
    /// Spells in the preview content, keyed by source.
    ///
    /// None of the spells in the preview content is a copy of another, so each file is decoded by itself.
    static let previews: [String: Spells] = {
        guard case let .indexed(indexPath, basePath) = location else {
            preconditionFailure("The preview content expects a file of spells for each source")
        }

        let configuration = emptyConfiguration(editions: Catalog.preview.editions)
        return Index(previewContentPath: indexPath).entries.mapValues { path in
            do {
                let data = try Data(contentsOf: URL.previewContent.appending(path: "\(basePath)/\(path)"))
                return try JSONDecoder().decode(Spells.self, from: data, configuration: configuration)
            } catch {
                preconditionFailure("\(path) could not be decoded as Spells: \(error)")
            }
        }
    }()
}
