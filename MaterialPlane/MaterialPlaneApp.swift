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
        DocumentGroup(newDocument: { DungeonDocument() }) { file in
            DungeonMasterView(document: file.document)
        }
        .defaultSize(width: 1200, height: 675)
        .windowToolbarStyle(.unified(showsTitle: false))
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

        // FIXME: Should be a better way than sending the Dungeon reference.
        WindowGroup(id: "player", for: Dungeon.self) { $dungeon in
            if let dungeon {
                PlayerView(dungeon: .constant(dungeon))
            } else {
                Text("No dungeon selected")
            }
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commandsRemoved()
    }
}
