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
    @State var camera = Camera()

    @State var showMapImporter = false

    var body: some View {
        DungeonView(dungeon: dungeon, camera: camera)
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button {
                    camera.scale /= camera.scaleFactor
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .help("Zoom Out")

                Button {
                    camera.scale = 1.0
                } label: {
                    Label("Actual Size", systemImage: "1.magnifyingglass")
                }
                .help("Actual Size")
                .disabled(abs(camera.scale - 1.0) < 0.01)

                Button {
                    camera.scale *= camera.scaleFactor
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .help("Zoom In")
            }

            ToolbarItem(placement: .automatic) {
                ScreenMenu(screenManager: screenManager, dungeon: dungeon)
            }
        }
        .focusedValue(\.camera, camera)
        .focusedValue(\.dungeon, dungeon)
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
    DungeonMasterView(dungeon: Dungeon.world)
        .environment(ScreenManager.shared)
}
