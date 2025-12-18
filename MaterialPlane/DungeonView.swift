//
//  DungeonView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftUI

struct DungeonView: View {
    @Environment(PlayerScreenController.self) var playerScreenController
    @State var camera = Camera()

    let dungeon: Dungeon

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                DungeonSceneRepresentable(camera: camera)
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
                PlayerScreenMenu(playerScreenController: playerScreenController)
            }
        }
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedValue(\.camera, camera)
    }
}

#Preview {
    DungeonView(dungeon: Dungeon.world)
        .environment(PlayerScreenController.shared)
}
