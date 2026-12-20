//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import OSLog
import SwiftUI

/// Player View of a dungeon, shown to the players on the table.
struct PlayerView: View {
    /// Session connecting to dungeon master's view.
    private let session: Session

    /// Dungeon to display.
    @Bindable private var dungeon: Dungeon

    /// Initialize a Player View.
    ///
    /// - Parameters:
    ///   - session: Session connecting to dungeon master's view.
    ///   - dungeon: Dungeon to display.
    init(session: Session, dungeon: Dungeon) {
        self.session = session
        self.dungeon = dungeon
    }

    var body: some View {
        let fileName = dungeon.configuration?.fileURL?.fileName
            ?? String(localized: "Untitled", comment: "File name of a dungeon that hasn't been saved.")

        GeometryReader { geometry in
            DungeonView(dungeon: dungeon)
                .contentShape(
                    Rectangle()
                        .offset(x: 0, y: geometry.safeAreaInsets.top),
                )
                .ignoresSafeArea()
        }
        .navigationTitle(
            Text("\(fileName) (Player View)"),
        )
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedSceneValue(dungeon)
        .focusedSceneValue(session)
        .focusedSceneValue(\.playerCamera, $dungeon.cameras.player)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            Logger.views.debug("💾 Player")
            Logger.views.debug("session = \(session.id, privacy: .public)")
            Logger.views.debug(
                "dungeon = \(String(describing: Unmanaged.passUnretained(dungeon).toOpaque()), privacy: .public)",
            )
            Logger.views.debug("url = \(dungeon.configuration?.fileURL?.filePath ?? "—")")
        }
    }
}

#Preview {
    @Previewable @State var session = Session()
    @Previewable @State var dungeon = Dungeon()
    PlayerView(session: session, dungeon: dungeon)
}
