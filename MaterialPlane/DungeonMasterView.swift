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

    @State var showMapImporter = false

    var body: some View {
        DungeonView(dungeon: dungeon, viewport: viewport)
        .focusedSceneValue(\.dungeon, dungeon)
        .focusedSceneValue(\.viewport, viewport)
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button {
                    viewport.scale /= viewport.scaleFactor
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .help("Zoom Out")

                Button {
                    viewport.scale = 1.0
                } label: {
                    Label("Actual Size", systemImage: "1.magnifyingglass")
                }
                .help("Actual Size")
                .disabled(abs(viewport.scale - 1.0) < 0.01)

                Button {
                    viewport.scale *= viewport.scaleFactor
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
        .fileImporter(isPresented: $showMapImporter, allowedContentTypes: [.image, .movie]) { result in
            switch result {
            case .success(let url):
                dungeon.mapUrl = url
            case .failure(let error):
                // FIXME: Don't crash here
                fatalError("Error: \(error.localizedDescription)")
            }
        }
        .onAppear {
            if dungeon.mapUrl == nil {
                showMapImporter = true
            }
        }
    }
}

#Preview {
    DungeonMasterView(dungeon: Dungeon())
        .environment(ScreenManager.shared)
}
