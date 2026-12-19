//
//  Bestiary+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition

extension Bestiary {
    /// Bestiaries in the preview content, keyed by source.
    static let previews: [String: Bestiary] = Index(previewContentPath: jsonIndexPath).entries.mapValues { path in
        Bestiary(previewContentPath: "\(jsonBasePath)/\(path)")
    }
}
