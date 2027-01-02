//
//  PreviewLibrary.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import SwiftData
import SwiftUI

/// Preview modifier providing the model container of a Library with the preview content imported.
///
/// Use the `library` preview trait for previews of views that query the Library:
///
/// ```swift
/// #Preview(traits: .library) {
///     CreatureList(searchText: "", searchClassic: false)
/// }
/// ```
struct PreviewLibrary {}

extension PreviewLibrary: PreviewModifier {
    /// Creates an in-memory model container, shared by all previews using this modifier, with an imported
    /// `SourceIndex` for each source of the preview content, holding its creatures and spells.
    /// - Returns: Model container.
    static func makeSharedContext() async throws -> ModelContainer {
        let modelContainer = try ModelContainer(
            for: OriginIndex.self,
            SourceIndex.self,
            EntityIndex.self,
            MapIndex.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true),
        )

        // A source that the catalog of the preview content doesn't offer goes by its identifier.
        let creatures = Dictionary(grouping: Creature.previews, by: \.source)
        let spells = Dictionary(grouping: Spell.previews, by: \.source)
        for identifier in Set(creatures.keys).union(spells.keys) {
            let source = Catalog.preview.sources.first { $0.identifier == identifier }
                ?? Source(name: identifier, identifier: identifier, kind: .other)
            let sourceIndex = try SourceIndex(source)
            sourceIndex.isImported = true
            modelContainer.mainContext.insert(sourceIndex)
            try sourceIndex.entityIndexes.append(
                contentsOf: (creatures[identifier] ?? []).map { try EntityIndex($0, entity: .creature) },
            )
            try sourceIndex.entityIndexes.append(
                contentsOf: (spells[identifier] ?? []).map { try EntityIndex($0, entity: .spell) },
            )
        }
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
    /// Model container of a Library with the preview content imported.
    static var library: Self {
        .modifier(PreviewLibrary())
    }
}
