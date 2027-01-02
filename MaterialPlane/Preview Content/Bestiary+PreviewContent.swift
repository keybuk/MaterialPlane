//
//  Bestiary+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import Foundation

extension Bestiary {
    /// Bestiaries in the preview content, keyed by source.
    ///
    /// Creatures that are copies are resolved from the other bestiaries and the creature templates in the preview
    /// content. Each creature is followed by its versions, which may come from another source.
    static let previews: [String: Bestiary] = {
        guard case let .shared(templatesPath) = CreatureTemplates.location,
              case let .indexed(indexPath, basePath) = location
        else {
            preconditionFailure("The preview content expects one file of templates and a bestiary for each source")
        }

        let editions = Catalog.preview.editions
        let templates: CreatureTemplates
        do {
            let data = try Data(contentsOf: URL.previewContent.appending(path: templatesPath))
            templates = try JSONDecoder().decode(CreatureTemplates.self, from: data, configuration: editions)
        } catch {
            preconditionFailure("\(templatesPath) could not be decoded as CreatureTemplates: \(error)")
        }
        var configuration = emptyConfiguration(editions: editions)
        configuration.creatures.templates = Dictionary(
            templates.templates.map { ($0.uid, $0) },
            uniquingKeysWith: { first, _ in first },
        )

        // A bestiary whose creatures copy those of another is decoded again once the other has been.
        var previews: [String: Bestiary] = [:]
        var pending = Index(previewContentPath: indexPath).entries
        while !pending.isEmpty {
            let decoded = pending.compactMapValues { path -> Bestiary? in
                do {
                    let data = try Data(contentsOf: URL.previewContent.appending(path: "\(basePath)/\(path)"))
                    return try JSONDecoder().decode(Bestiary.self, from: data, configuration: configuration)
                } catch is UnresolvedCopiesError {
                    return nil
                } catch {
                    preconditionFailure("\(path) could not be decoded as Bestiary: \(error)")
                }
            }
            if decoded.isEmpty {
                preconditionFailure(
                    "\(pending.keys.sorted()) copy creatures or apply templates that aren't in the preview content; "
                        + "add them with Scripts/update-preview-content.py",
                )
            }

            for creature in decoded.values.flatMap(\.creatures) {
                configuration.creatures.parents[creature.uid] = creature
            }
            previews.merge(decoded) { _, decoded in decoded }
            pending = pending.filter { decoded[$0.key] == nil }
        }

        return previews
    }()
}
