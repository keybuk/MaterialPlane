//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    @Binding var dungeon: Dungeon

    @State private var camera = Camera()

    var body: some View {
        GeometryReader { geometry in
            DungeonView(dungeon: $dungeon,
                        camera: $camera,
                        selectedTool: .constant(.hand),
                        isDungeonMaster: false,
                        insets: geometry.safeAreaInsets)
                .contentShape(
                    Rectangle()
                        .offset(x: 0, y: geometry.safeAreaInsets.top),
                )
                .ignoresSafeArea()
        }
        .focusedSceneValue(\.dungeon, $dungeon)
        .toolbarBackground(.hidden, for: .windowToolbar)
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    PlayerView(dungeon: $dungeon)
}
