//
//  TokenFileImporter.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI
import UniformTypeIdentifiers

/// Modifier that presents a file importer for tokens.
struct TokenFileImporterModifier: ViewModifier {
    /// Dungeon to import into.
    private let dungeon: Dungeon

    /// Camera to use for positioning.
    private let camera: Camera

    /// Whether the file importer is shown.
    @State private var showTokenFileImporter: Bool = false

    /// Initialize a token file importer.
    ///
    /// - Parameters:
    ///   - dungeon: Dungeon to import tokens into.
    ///   - camera: Camera to use for positioning.
    init(dungeon: Dungeon, camera: Camera) {
        self.dungeon = dungeon
        self.camera = camera
    }

    func body(content: Content) -> some View {
        // Only one fileImporter works on a given view hierarchy, so we have to attach it to a background view.
        content
            .background {
                EmptyView()
                    .fileImporter(isPresented: $showTokenFileImporter,
                                  allowedContentTypes: [.image])
                    { result in
                        switch result {
                        case let .success(url):
                            // FIXME: Don't crash here
                            do {
                                try dungeon.addToken(fromSecurityScopedResource: url,
                                                     at: CGRect(origin: camera.position, bounds: dungeon.gridSize)
                                                         .snapTo(dungeon.gridSize))
                            } catch {
                                fatalError("Error: \(error.localizedDescription)")
                            }
                        case let .failure(error):
                            // FIXME: Don't crash here
                            fatalError("Error: \(error.localizedDescription)")
                        }
                    }
                    .focusedSceneValue(\.showTokenFileImporter, $showTokenFileImporter)
            }
    }
}

extension View {
    /// Present a file importer for tokens when the `showTokenFileImporter` focused value is set.
    /// - Parameters:
    ///   - dungeon: Dungeon to import tokens into.
    ///   - camera: Camera to use for positioning.
    /// - Returns: View that presents the file importer.
    func tokenFileImporter(dungeon: Dungeon, camera: Camera) -> some View {
        modifier(TokenFileImporterModifier(dungeon: dungeon, camera: camera))
    }
}

extension FocusedValues {
    /// Binding to whether the focused scene shows its token file importer.
    @Entry var showTokenFileImporter: Binding<Bool>?
}
