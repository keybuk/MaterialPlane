//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    @ObservedObject var dungeon: Dungeon

    var body: some View {
        let camera = Binding {
            dungeon.camera[.player]!
        } set: {
            dungeon.camera[.player] = $0
        }

        GeometryReader { geometry in
            DungeonView(dungeon: dungeon,
                        role: .player,
                        selectedTool: .constant(.hand),
                        insets: geometry.safeAreaInsets)
                .contentShape(
                    Rectangle()
                        .offset(x: 0, y: geometry.safeAreaInsets.top),
                )
                .ignoresSafeArea()
        }
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedSceneValue(\.camera, camera)
    }
}

#Preview {
    @Previewable @StateObject var dungeon = Dungeon()
    PlayerView(dungeon: dungeon)
}
