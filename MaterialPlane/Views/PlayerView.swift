//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    /// Session connecting to dungeon master's view.
    private let session: Session

    /// Dungeon to display.
    @Bindable private var dungeon: Dungeon

    /// Initialize a player's view view.
    ///
    /// - Parameters:
    ///   - session: Session connecting to dungeon master's view.
    ///   - dungeon: Dungeon to display.
    init(session: Session, dungeon: Dungeon) {
        self.session = session
        self.dungeon = dungeon
    }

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
        .focusedSceneValue(\.playerCamera, $dungeon.cameras.player)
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
