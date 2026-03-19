//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    var session: Session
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
        .focusedSceneValue(\.role, .player)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            print("💾 Player")
            print("session = \(session.id)")
            print("dungeon = \(Unmanaged.passUnretained(dungeon).toOpaque())")
        }
    }
}

#Preview {
    @Previewable @State var session = Session()
    @Previewable @StateObject var dungeon = Dungeon()
    PlayerView(session: session, dungeon: dungeon)
}
