//
//  DungeonMasterView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import FifthEdition
import OrderedCollections
import OSLog
import SwiftUI
import UniformTypeIdentifiers

/// Dungeon Master's view of a dungeon, with the creature list and inspector.
struct DungeonMasterView: View {
    /// Action that dismisses a window.
    /// Undo manager of the document.
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.undoManager) private var undoManager

    /// Dungeon to display.
    @Bindable private var dungeon: Dungeon

    /// Session linking this view to its Player Views, kept when the scene is restored.
    /// Editor settings.
    /// Whether the inspector is shown.
    /// Visibility of the creature list sidebar.
    @SceneStorage("DungeonMasterView.session") private var session = Session()
    @State private var editor = Editor()
    @State private var showInspector: Bool = true
    @State private var showSidebar: NavigationSplitViewVisibility = .all

    /// Text to search the creature list for.
    /// Whether the creature list searches classic sources instead of modern.
    @State private var creatureSearchText: String = ""
    @State private var creatureSearchClassic = false

    /// Initialize a dungeon master's view.
    ///
    /// - Parameter dungeon: Dungeon to display.
    init(dungeon: Dungeon) {
        self.dungeon = dungeon
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $showSidebar) {
            CreatureList(searchText: creatureSearchText, searchClassic: creatureSearchClassic)
                .searchable(text: $creatureSearchText, placement: .sidebar)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Picker("Edition", selection: $creatureSearchClassic) {
                                Text(Edition.legacy.name())
                                    .tag(true)
                                Text(Edition.modern.name())
                                    .tag(false)
                            }
                            .pickerStyle(.inline)
                        } label: {
                            Label("Filter", systemImage: "line.3.horizontal.decrease")
                        }
                    }
                }
                .navigationSplitViewColumnWidth(ideal: 250)
        } detail: {
            DungeonView(dungeon: dungeon,
                        editor: Binding($editor))
                .ignoresSafeArea()
        }
        .inspector(isPresented: $showInspector) {
            DungeonInspector(dungeon: dungeon)
                .inspectorColumnWidth(min: 250, ideal: 250, max: 400)
                .toolbar {
                    Button {
                        showInspector.toggle()
                    } label: {
                        Label("Show Inspector", systemImage: "sidebar.right")
                    }
                }
        }
        .toolbar {
            // Always available toolbars.
            ToolsToolbar(editor: $editor)
            CameraToolbar(camera: $dungeon.cameras.dungeonMaster)
            #if DEBUG
            DebugToolbar(camera: $dungeon.cameras.dungeonMaster)
            #endif

            // Tool-specific toolbars.
            #if DEBUG
            if editor.tool == .effect {
                EffectToolbar(editor: $editor)
            }
            #endif
        }
        .mapFileImporter(dungeon: dungeon)
        .tokenFileImporter(dungeon: dungeon, camera: dungeon.cameras.dungeonMaster)
        .focusedSceneValue(dungeon)
        .focusedSceneValue(session)
        .focusedSceneValue(\.dungeonMasterCamera, $dungeon.cameras.dungeonMaster)
        .focusedSceneValue(\.playerCamera, $dungeon.cameras.player)
        .focusedSceneValue(\.editor, $editor)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            Logger.views.debug("💾 Dungeon Master")
            Logger.views.debug("session = \(session.id, privacy: .public)")
            Logger.views.debug(
                "dungeon ← \(String(describing: Unmanaged.passUnretained(dungeon).toOpaque()), privacy: .public)",
            )
            Logger.views.debug("url ← \(dungeon.configuration?.fileURL?.filePath ?? "—")")
            session.dungeon = dungeon

            // In the AppKit world, Dungeon (as an NSDocument subclass) would have an undoManager already;
            // but in SwiftUI we have to obtain it from the Environment (where it's placed because we use Document).
            // Registering undo actions with it is also how SwiftUI knows the document has unsaved changes.
            Logger.views.debug("undoManager = \(String(describing: undoManager), privacy: .public)")
            dungeon.undoManager = undoManager
        }
        .onChange(of: undoManager) { _, _ in
            // Also make sure we update the Dungeon if the undoManager changes.
            Logger.views.debug("undoManager ← \(String(describing: undoManager), privacy: .public)")
            dungeon.undoManager = undoManager
        }
        .onDisappear {
            // Close the player window too.
            dismissWindow(id: "player", value: session.id)
        }
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    DungeonMasterView(dungeon: dungeon)
}
