//
//  MapFileImporter.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct MapFileImporterModifier: ViewModifier {
    /// Dungeon to import into.
    private let dungeon: Dungeon

    @State private var showMapFileImporter: Bool = false

    /// Initialize a map file importer.
    ///
    /// - Parameter dungeon: Dungeon to import maps into.
    init(dungeon: Dungeon) {
        self.dungeon = dungeon
    }

    func body(content: Content) -> some View {
        // Only one fileImporter works on a given view hierarchy, so we have to attach it to a background view.
        content
            .background {
                EmptyView()
                    .fileImporter(isPresented: $showMapFileImporter,
                                  allowedContentTypes: [.audiovisualContent, .image])
                    { result in
                        switch result {
                        case let .success(url):
                            // FIXME: Don't crash here
                            do {
                                try dungeon.addMap(fromSecurityScopedResource: url)
                            } catch {
                                fatalError("Error: \(error.localizedDescription)")
                            }
                        case let .failure(error):
                            // FIXME: Don't crash here
                            fatalError("Error: \(error.localizedDescription)")
                        }
                    }
                    .focusedSceneValue(\.showMapFileImporter, $showMapFileImporter)
            }
    }
}

extension View {
    func mapFileImporter(dungeon: Dungeon /* , isPresented: Binding<Bool> */ ) -> some View {
        modifier(MapFileImporterModifier(dungeon: dungeon /* , isPresented: isPresented */ ))
    }
}

extension FocusedValues {
    @Entry var showMapFileImporter: Binding<Bool>?
}
