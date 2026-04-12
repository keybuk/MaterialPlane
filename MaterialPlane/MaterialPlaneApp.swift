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
    var body: some Scene {
        DocumentGroup(newDocument: { DungeonDocument() }) { file in
            DungeonMasterView(dungeon: file.document.dungeon)
        }
        .defaultSize(width: 1200, height: 675)
        .commands {
            CameraCommands()
            HelpCommands()
            InsertCommands()
            InspectorCommands()
            PasteboardCommands()
            PlayerCommands()
            ScreenCommands()
            SidebarCommands()
            ToolsCommands()
        }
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
