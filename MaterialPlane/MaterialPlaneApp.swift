//
//  MaterialPlaneApp.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import IdentifiedCollections
import SwiftData
import SwiftUI

@main
struct MaterialPlaneApp: App {
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openWindow) private var openWindow

    @State private var activities = Activities()
    @State private var importChecked = false

    init() {
        // Staged assets only need to last as long as the app is running.
        Task {
            await AssetStaging.removeStaleDirectories()
        }
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main,
        ) { _ in
            AssetStaging.removeDirectory()
        }
    }

    var body: some Scene {
        DocumentGroup { dungeon in
            DungeonMasterView(dungeon: dungeon)
                .importTask(activities: activities, importChecked: $importChecked)
        } makeDocument: { configuration, _ in
            Dungeon(configuration: configuration)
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

        Window("Activity", id: "activity") {
            ActivitiesView(activities: activities)
                .windowFullScreenBehavior(.disabled)
                .windowMinimizeBehavior(.disabled)
                .windowResizeBehavior(.disabled)
        }
        .onChange(of: activities.current.isEmpty) {
            Task {
                if !activities.current.isEmpty {
                    openWindow(id: "activity")
                } else {
                    // To prevent unsightly bouncing, don't close immediately in case a new activity is added.
                    try? await Task.sleep(for: .seconds(0.5))
                    if activities.current.isEmpty {
                        dismissWindow(id: "activity")
                    }
                }
            }
        }
        .defaultPosition(.topLeading)
        .windowLevel(.floating)
        .windowManagerRole(.associated)
        .windowResizability(.contentSize)
        .restorationBehavior(.disabled)
    }
}
