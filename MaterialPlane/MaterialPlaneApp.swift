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
        WindowGroup(id: "dungeon-master", for: Dungeon.ID.self) { $dungeonID in
            DungeonMasterView(dungeon: Dungeon.from(id: dungeonID))
                .environment(screenManager)
                .modelContainer(for: [
                    ContentIndex.self,
                    CreatureIndex.self,
                ])
        } defaultValue: {
            Dungeon().id
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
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

        WindowGroup(id: "player", for: Dungeon.ID.self) { $dungeonID in
            if let dungeonID {
                PlayerView(dungeon: Dungeon.from(id: dungeonID))
            } else {
                Text("No dungeon selected")
            }
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commandsRemoved()
    }
}
