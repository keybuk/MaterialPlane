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
    @State private var editor = Editor(isPlayerView: true)

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                DungeonView(dungeon: $dungeon, camera: $camera, editor: editor, insets: geometry.safeAreaInsets)
                    .contentShape(
                        Rectangle()
                            .offset(x: 0, y: geometry.safeAreaInsets.top),
                    )

                LinearGradient(
                    colors: [
                        Color.black.opacity(2 / 3),
                        Color.clear,
                    ],
                    startPoint: .top,
                    endPoint: .bottom,
                )
                .frame(height: geometry.safeAreaInsets.top)
            }
            .ignoresSafeArea()
        }
        .focusedSceneValue(\.dungeon, $dungeon)
        .focusedSceneValue(\.editor, editor)
        .toolbarBackground(.hidden, for: .windowToolbar)
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    PlayerView(dungeon: $dungeon)
}
