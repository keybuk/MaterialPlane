//
//  DungeonMasterView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import OrderedCollections
import SwiftUI
import UniformTypeIdentifiers

struct DungeonMasterView: View {
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.undoManager) private var undoManager

    @Bindable var dungeon: Dungeon

    @SceneStorage("DungeonMasterView.session") private var session = Session()
    @State private var editor = Editor()
    @State private var showInspector: Bool = true
    @State private var showSidebar: NavigationSplitViewVisibility = .all

    @SceneStorage("DungeonMasterView.sidebar") private var sidebar = Sidebar.encounter

    @State private var creatureSearchText: String = ""
    @State private var creatureSearchClassic = false

    var body: some View {
        NavigationSplitView(columnVisibility: $showSidebar) {
            VStack(spacing: 0) {
                Picker("Sidebar", selection: $sidebar) {
                    Text("Encounter")
                        .tag(Sidebar.encounter)
                    Text("Creatures")
                        .tag(Sidebar.creatures)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(8)

                switch sidebar {
                case .encounter:
                    EncounterList(dungeon: dungeon)
                case .creatures:
                    CreatureList(searchText: creatureSearchText, searchClassic: creatureSearchClassic)
                        .searchable(text: $creatureSearchText, placement: .sidebar)
                        .toolbar {
                            ToolbarItem(placement: .primaryAction) {
                                Menu {
                                    Picker("Edition", selection: $creatureSearchClassic) {
                                        Text("5e")
                                            .tag(true)
                                        Text("5.5e")
                                            .tag(false)
                                    }
                                    .pickerStyle(.inline)
                                } label: {
                                    Label("Filter", systemImage: "line.3.horizontal.decrease")
                                }
                            }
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
            DungeonInspector()
                .inspectorColumnWidth(250)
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
            CameraToolbar(camera: $dungeon.camera[.dungeonMaster])
            #if DEBUG
            DebugToolbar(camera: $dungeon.camera[.dungeonMaster])
            #endif

            // Tool-specific toolbars.
            #if DEBUG
            if editor.tool == .effect {
                EffectToolbar(editor: $editor)
            }
            #endif
        }
        .mapFileImporter(dungeon: dungeon)
        .tokenFileImporter(dungeon: dungeon, camera: dungeon.camera[.dungeonMaster])
        .focusedSceneValue(dungeon)
        .focusedSceneValue(session)
        .focusedSceneValue(\.camera, $dungeon.camera[.dungeonMaster])
        .focusedSceneValue(\.playerCamera, $dungeon.camera[.player])
        .focusedSceneValue(\.editor, $editor)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            print("💾 Dungeon Master")
            print("session = \(session.id)")
            print("dungeon ← \(Unmanaged.passUnretained(dungeon).toOpaque())")
            print("url ← \(dungeon.configuration?.fileURL?.filePath ?? "—")")
            session.dungeon = dungeon

            // In the AppKit world, Dungeon (as an NSDocument subclass) would have an undoManager already;
            // but in SwiftUI we have to obtain it from the Environment (where it's placed because we use Document).
            // Registering undo actions with it is also how SwiftUI knows the document has unsaved changes.
            print("undoManager = \(Unmanaged.passUnretained(undoManager!).toOpaque())")
            dungeon.undoManager = undoManager
        }
        .onChange(of: undoManager) { _, _ in
            // Also make sure we update the Dungeon if the undoManager changes.
            print("undoManager ← \(Unmanaged.passUnretained(undoManager!).toOpaque())")
            dungeon.undoManager = undoManager
        }
        .onDisappear {
            // Close the player window too.
            dismissWindow(id: "player", value: session.id)
        }
    }
}

extension DungeonMasterView {
    /// Contents of the sidebar.
    enum Sidebar: String {
        case encounter
        case creatures
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    DungeonMasterView(dungeon: dungeon)
}
