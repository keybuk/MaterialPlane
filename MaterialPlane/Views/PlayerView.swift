//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    @Binding var dungeon: Dungeon

    var body: some View {
        let camera = Binding {
            dungeon.camera[.player]!
        } set: {
            dungeon.camera[.player] = $0
        }

        GeometryReader { geometry in
            DungeonView(dungeon: $dungeon,
                        role: .player,
                        selectedTool: .constant(.hand),
                        insets: geometry.safeAreaInsets)
                .contentShape(
                    Rectangle()
                        .offset(x: 0, y: geometry.safeAreaInsets.top),
                )
                .ignoresSafeArea()
        }
        .focusedSceneValue(\.dungeon, $dungeon)
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedSceneValue(\.camera, camera)
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    PlayerView(dungeon: $dungeon)
}
