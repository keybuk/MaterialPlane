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
        GeometryReader { geometry in
            DungeonView(dungeon: dungeon,
                        url: session.url)
                .contentShape(
                    Rectangle()
                        .offset(x: 0, y: geometry.safeAreaInsets.top),
                )
                .ignoresSafeArea()
        }
        .navigationTitle(
            Text("\(session.url?.fileName ?? "Untitled") (Player View)"),
        )
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedSceneObject(dungeon)
        .focusedSceneValue(\.playerCamera, $dungeon.cameras.player)
        .focusedSceneValue(session)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            print("💾 Player")
            print("session = \(session.id)")
            print("dungeon = \(Unmanaged.passUnretained(dungeon).toOpaque())")
            print("url = \(session.url?.filePath ?? "—")")
        }
    }
}

#Preview {
    @Previewable @State var session = Session()
    @Previewable @StateObject var dungeon = Dungeon()
    PlayerView(session: session, dungeon: dungeon)
}
