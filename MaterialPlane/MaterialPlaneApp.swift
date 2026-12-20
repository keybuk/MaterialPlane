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

    /// Model container for imported 5etools content.
    ///
    /// Previews run the app, so they would open the on-disk store too; that can take long enough for a preview to
    /// time out, and previews have their own content anyway, so they get an empty in-memory store instead.
    private static let modelContainer: ModelContainer = {
        let isRunningForPreviews = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        do {
            return try ModelContainer(
                for: ContentIndex.self,
                CreatureIndex.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: isRunningForPreviews),
            )
        } catch {
            preconditionFailure("Model container could not be created: \(error)")
        }
    }()

    init() {
        // Staged assets only need to last as long as the app is running. Removing those of previous runs happens
        // away from the main actor; the task only waits for it.
        let stage = AssetStage.shared
        Task {
            await stage.removeStaleDirectories()
        }
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main,
        ) { _ in
            stage.removeDirectory()
        }
    }

    var body: some Scene {
        DocumentGroup { dungeon in
            DungeonMasterView(dungeon: dungeon)
                .importTask(activities: activities, importChecked: $importChecked)
        } makeDocument: { configuration, _ in
            Dungeon(configuration: configuration, modelContainer: Self.modelContainer)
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
        .modelContainer(Self.modelContainer)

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

        Window("Library", id: "library") {
            LibraryView()
        }
        .defaultSize(width: 1000, height: 700)
        .modelContainer(Self.modelContainer)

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
