//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    var session: Session
    @Bindable var dungeon: Dungeon

    var body: some View {
        GeometryReader { geometry in
            DungeonView(dungeon: dungeon)
                .contentShape(
                    Rectangle()
                        .offset(x: 0, y: geometry.safeAreaInsets.top),
                )
                .ignoresSafeArea()
        }
        .navigationTitle(
            Text("\(dungeon.configuration?.fileURL?.fileName ?? "Untitled") (Player View)"),
        )
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedSceneValue(dungeon)
        .focusedSceneValue(session)
        .focusedSceneValue(\.camera, $dungeon.camera[.player])
        .focusedSceneValue(\.playerCamera, $dungeon.camera[.player])
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            print("💾 Player")
            print("session = \(session.id)")
            print("dungeon = \(Unmanaged.passUnretained(dungeon).toOpaque())")
            print("url = \(dungeon.configuration?.fileURL?.filePath ?? "—")")
        }
    }
}

#Preview {
    @Previewable @State var session = Session()
    @Previewable @State var dungeon = Dungeon()
    PlayerView(session: session, dungeon: dungeon)
}
