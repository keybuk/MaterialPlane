//
//  PreviewContentIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import SwiftData
import SwiftUI

/// Preview modifier providing a model container with the preview content imported.
///
/// Use the ``SwiftUICore/PreviewTrait/contentIndex`` trait for previews of views that query the imported content:
///
/// ```swift
/// #Preview(traits: .contentIndex) {
///     CreatureList(searchText: "", searchClassic: false)
/// }
/// ```
struct PreviewContentIndex {}

extension PreviewContentIndex: PreviewModifier {
    /// Creates an in-memory model container, shared by all previews using this modifier, with an imported
    /// `ContentIndex` holding every creature in the preview content.
    /// - Returns: Model container.
    static func makeSharedContext() async throws -> ModelContainer {
        let modelContainer = try ModelContainer(
            for: ContentIndex.self,
            CreatureIndex.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true),
        )

        let releasesURL = URL.previewContent.appending(path: "releases")
        let sourceReleases = try await GitHubRelease.releasesFrom(url: releasesURL.appending(path: "5etools-src.json"))
        let imageReleases = try await GitHubRelease.releasesFrom(url: releasesURL.appending(path: "5etools-img.json"))
        guard let sourceRelease = sourceReleases.first,
              let imageRelease = imageReleases.first,
              let contentIndex = ContentIndex(sourceRelease: sourceRelease, imageRelease: imageRelease)
        else {
            preconditionFailure("Preview releases could not be decoded")
        }

        contentIndex.shouldImport = true
        contentIndex.isImported = true
        for creature in Creature.previews {
            guard let creatureIndex = CreatureIndex(creature) else {
                preconditionFailure("\(creature.name) (\(creature.source)) could not be indexed")
            }
            contentIndex.creatureIndexes.append(creatureIndex)
        }

        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        return modelContainer
    }

    /// Gives the content the shared model container.
    /// - Parameters:
    ///   - content: View to modify.
    ///   - context: Model container from ``makeSharedContext()``.
    /// - Returns: Modified view.
    func body(content: Content, context: ModelContainer) -> some View {
        content.modelContainer(context)
    }
}

@MainActor
extension PreviewTrait where T == Preview.ViewTraits {
    /// Model container with the preview content imported.
    static var contentIndex: Self {
        .modifier(PreviewContentIndex())
    }
}
