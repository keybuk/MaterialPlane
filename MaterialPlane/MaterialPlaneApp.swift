//
//  MaterialPlaneApp.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftData
import SwiftUI

@main
struct MaterialPlaneApp: App {
    @State private var screenManager = ScreenManager.shared

    var body: some Scene {
        DocumentGroup(newDocument: { Dungeon() }) { file in
            DungeonMasterView(dungeon: file.document)
        }
        .defaultSize(width: 1200, height: 675)
        .commands {
            // Edit menu
            EditCommands()

            // View menu
            SidebarCommands()
            InspectorCommands()
            ViewCommands()
            ScreenCommands(screenManager: screenManager)

            // Insert menu
            InsertCommands()

            // Tools menu
            ToolsCommands()
        }
        .environment(screenManager)
        .modelContainer(for: [
            ContentIndex.self,
            CreatureIndex.self,
        ])

        WindowGroup(id: "player", for: Session.ID.self) { $id in
            if let id,
               let session = Session.with(id: id),
               let dungeon = session.dungeon
            {
                PlayerView(session: session, dungeon: dungeon)
            } else {
                Spacer()
            }
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commandsRemoved()
    }
}
