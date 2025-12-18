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
    @State var camera = Camera()

    @State var showMapImporter = false

    let dungeon: Dungeon

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                DungeonView(dungeon: dungeon, camera: camera)
                    .contentShape(
                        Rectangle()
                            .offset(x: 0, y: geometry.safeAreaInsets.top)
                    )

                LinearGradient(
                    colors: [
                        Color.black.opacity(2/3),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: geometry.safeAreaInsets.top)
            }
            .ignoresSafeArea()
        }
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
        .toolbarBackground(.hidden, for: .windowToolbar)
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
