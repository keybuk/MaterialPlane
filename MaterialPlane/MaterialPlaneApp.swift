//
//  MaterialPlaneApp.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import IdentifiedCollections
import SwiftData
import SwiftUI

/// Material Plane, an in-person virtual table top.
@main
struct MaterialPlaneApp: App {
    /// Batches of sources that the Library is importing.
    @State private var importProgress = ImportProgress()

    /// Whether the Library had no imported sources when the app started.
    ///
    /// Previews run the app with an empty store, and have no use for the window.
    private static let isLibraryEmpty: Bool = if ProcessInfo.processInfo.isRunningForPreviews {
        false
    } else if let count = try? libraryContainer.mainContext.fetchCount(SourceIndex.fetchDescriptorForImported()) {
        count == 0
    } else {
        false
    }

    /// Model container for the Library: the catalogs that the user has added, and the sources imported from them.
    ///
    /// Previews run the app, so they would open the on-disk store too; that can take long enough for a preview to
    /// time out, and previews have their own content anyway, so they get an empty in-memory store instead.
    private static let libraryContainer: ModelContainer = {
        do {
            return try ModelContainer(
                for: OriginIndex.self,
                SourceIndex.self,
                EntityIndex.self,
                MapIndex.self,
                configurations: ModelConfiguration(
                    "Library",
                    isStoredInMemoryOnly: ProcessInfo.processInfo.isRunningForPreviews,
                ),
            )
        } catch {
            preconditionFailure("Library model container could not be created: \(error)")
        }
    }()

    /// Initialize the app.
    init() {
        // Staged assets only need to last as long as the app is running. Removing those of previous runs happens
        // away from the main actor; the task only waits for it.
        let quartermaster = Quartermaster.shared
        Task {
            await quartermaster.removeStaleDirectories()
        }

        // Nothing reads the store of the importer that the Library replaced. It was the default store, which the
        // Library's own never is.
        let oldStoreURL = ModelConfiguration().url
        Task.detached {
            FileManager.default.removeStore(at: oldStoreURL)
        }

        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main,
        ) { _ in
            quartermaster.removeDirectory()
        }
    }

    var body: some Scene {
        DocumentGroup { dungeon in
            DungeonMasterView(dungeon: dungeon)
        } makeDocument: { configuration, _ in
            Dungeon(configuration: configuration, modelContainer: Self.libraryContainer)
        }
        .defaultSize(width: 1200, height: 675)
        .commands {
            CameraCommands()
            HelpCommands()
            InsertCommands()
            InspectorCommands()
            LibraryCommands(modelContainer: Self.libraryContainer)
            PasteboardCommands()
            PlayerCommands()
            ScreenCommands()
            SidebarCommands()
            ToolsCommands()
        }
        .modelContainer(Self.libraryContainer)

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
                .environment(importProgress)
        }
        .defaultSize(width: 1100, height: 700)
        .defaultLaunchBehavior(Self.isLibraryEmpty ? .presented : .automatic)
        .keyboardShortcut("L")
        .modelContainer(Self.libraryContainer)
    }
}
