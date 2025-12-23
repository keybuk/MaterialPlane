//
//  DungeonMasterView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct DungeonMasterView: View {
    @Environment(ScreenManager.self) var screenManager

    let dungeon: Dungeon
    @State var viewport = Viewport()
    @State var editor = Editor()

    var body: some View {
        DungeonView(dungeon: dungeon, viewport: viewport)
            .focusedSceneValue(\.dungeon, dungeon)
            .focusedSceneValue(\.viewport, viewport)
            .focusedSceneValue(\.editor, editor)
            .toolbar {
                ToolbarItemGroup(placement: .automatic) {
                    Button {
                        viewport.zoomOut()
                    } label: {
                        Label("Zoom Out", systemImage: "minus.magnifyingglass")
                    }
                    .help("Zoom Out")

                    Button {
                        viewport.zoomToActualSize()
                    } label: {
                        Label("Actual Size", systemImage: "1.magnifyingglass")
                    }
                    .help("Actual Size")
                    .disabled(viewport.isActualSize)

                    Button {
                        viewport.zoomIn()
                    } label: {
                        Label("Zoom In", systemImage: "plus.magnifyingglass")
                    }
                    .help("Zoom In")
                }

                ToolbarItem(placement: .automatic) {
                    ScreenMenu(screenManager: screenManager) {
                        PlayerView(dungeon: dungeon)
                    }
                }
            }
            .fileImporter(isPresented: $editor.showMapImporter,
                          allowedContentTypes: [.image, .movie]) { result in
                switch result {
                case .success(let url):
                    dungeon.mapUrl = url
                case .failure(let error):
                    // FIXME: Don't crash here
                    fatalError("Error: \(error.localizedDescription)")
                }
            }
    }
}

#Preview {
    DungeonMasterView(dungeon: Dungeon())
        .environment(ScreenManager.shared)
}
