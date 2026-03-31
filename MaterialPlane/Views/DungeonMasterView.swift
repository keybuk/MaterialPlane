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
    @Environment(\.documentConfiguration) private var documentConfiguration
    @Environment(\.undoManager) private var undoManager

    @ObservedObject var dungeon: Dungeon

    @SceneStorage("DungeonMasterView.session") private var session = Session()
    @State private var selectedTool = Tool.select
    @State private var showInspector: Bool = true
    @State private var showSidebar: NavigationSplitViewVisibility = .all

    @State private var creatureSearchText: String = ""

    var body: some View {
        NavigationSplitView(columnVisibility: $showSidebar) {
            CreatureList(searchText: creatureSearchText)
                .searchable(text: $creatureSearchText, placement: .sidebar)
                .navigationSplitViewColumnWidth(ideal: 250)
        } detail: {
            GeometryReader { geometry in
                DungeonView(dungeon: dungeon,
                            role: .dungeonMaster,
                            url: documentConfiguration?.fileURL,
                            selectedTool: $selectedTool,
                            insets: geometry.safeAreaInsets)
                    .contentShape(
                        Rectangle()
                            .offset(x: 0, y: geometry.safeAreaInsets.top),
                    )
                    .ignoresSafeArea()
            }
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
            #if DEBUG
            DebugToolbar(camera: $dungeon.camera[.dungeonMaster])
            #endif
            ToolsToolbar(selectedTool: $selectedTool)
            #if DEBUG
            EffectToolbar(selectedTool: $selectedTool)
            #endif
            CameraToolbar(camera: $dungeon.camera[.dungeonMaster])
        }
        .toolbarBackground(.hidden, for: .automatic)
        .mapFileImporter(dungeon: dungeon)
        .tokenFileImporter(dungeon: dungeon, camera: dungeon.camera[.dungeonMaster])
        .importTask()
        .focusedSceneObject(dungeon)
        .focusedSceneValue(session)
        .focusedSceneValue(\.camera, $dungeon.camera[.dungeonMaster])
        .focusedSceneValue(\.role, .dungeonMaster)
        .focusedSceneValue(\.selectedTool, $selectedTool)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            print("💾 Dungeon Master")
            print("session = \(session.id)")
            print("dungeon ← \(Unmanaged.passUnretained(dungeon).toOpaque())")
            print("url ← \(documentConfiguration?.fileURL?.standardizedFileURL.path() ?? "—")")
            session.dungeon = dungeon
            session.url = documentConfiguration?.fileURL

            // In the AppKit world, Dungeon (as an NSDocument subclass) would have an undoManager already;
            // but in SwiftUI we have to obtain it from the Environment (where it's placed because we use Document).
            print("undoManager = \(Unmanaged.passUnretained(undoManager!).toOpaque())")
            dungeon.undoManager = undoManager
        }
        .onChange(of: undoManager) { _, _ in
            // Also make sure we update the Dungeon if the undoManager changes.
            print("undoManager ← \(Unmanaged.passUnretained(undoManager!).toOpaque())")
            dungeon.undoManager = undoManager
        }
        .onChange(of: documentConfiguration?.fileURL) { _, _ in
            // Update the session URL when it changes, e.g. on save.
            print("🕸️ URL changed")
            print("url ← \(documentConfiguration?.fileURL?.standardizedFileURL.path() ?? "—")")
            session.url = documentConfiguration?.fileURL
        }
        .onDisappear {
            // Close the player window too.
            dismissWindow(id: "player", value: session.id)
        }
    }
}

extension FocusedValues {
    @Entry var camera: Binding<Camera>?
    @Entry var role: Dungeon.Role?
    @Entry var selectedTool: Binding<Tool>?
}

#Preview {
    @Previewable @StateObject var dungeon = Dungeon()
    DungeonMasterView(dungeon: dungeon)
}
