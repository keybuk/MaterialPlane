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

    @State private var editor = Editor(role: .player, tool: .hand)

    var body: some View {
        GeometryReader { geometry in
            DungeonView(dungeon: dungeon,
                        editor: $editor,
                        url: session.url)
                .contentShape(
                    Rectangle()
                        .offset(x: 0, y: geometry.safeAreaInsets.top),
                )
                .ignoresSafeArea()
        }
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedSceneObject(dungeon)
        .focusedSceneValue(session)
        .focusedSceneValue(\.editor, $editor)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            print("💾 Player")
            print("session = \(session.id)")
            print("dungeon = \(Unmanaged.passUnretained(dungeon).toOpaque())")
            print("url = \(session.url?.standardizedFileURL.path(percentEncoded: false) ?? "—")")
        }
    }
}

#Preview {
    @Previewable @State var session = Session()
    @Previewable @StateObject var dungeon = Dungeon()
    PlayerView(session: session, dungeon: dungeon)
}
