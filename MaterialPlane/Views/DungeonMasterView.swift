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
    @State private var showMapImporter: Bool = false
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
            Text("Inspector")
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
            ToolbarItemGroup(placement: .automatic) {
                Picker("Tools", selection: $selectedTool) {
                    Label("Select", systemImage: "pointer.arrow")
                        .tag(Tool.select)
                        .help("Select Tokens")

                    Label("Hand", systemImage: "hand.raised.fill")
                        .tag(Tool.hand)
                        .help("Pan The Map")

                    Label("Grid", systemImage: "grid")
                        .tag(Tool.grid)
                        .help("Scale Map to Grid")

                    Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                        .tag(Tool.room)
                        .help("Create Rooms")

                    Label("Measure", systemImage: "ruler.fill")
                        .tag(Tool.measure)
                        .help("Measure Distances")
                }
                .pickerStyle(.segmented)
            }

            ToolbarItemGroup(placement: .automatic) {
                Picker("Area of Effect", selection: $selectedTool) {
                    Label("Sphere", systemImage: "circle")
                        .tag(Tool.effect(.sphere))
                        .help("Add a Sphere area effect")

                    Label("Emanation", systemImage: "smallcircle.filled.circle")
                        .tag(Tool.effect(.emanation))
                        .help("Add an Emanation area effect")

                    Label("Cylinder", systemImage: "cylinder")
                        .tag(Tool.effect(.cylinder))
                        .help("Add a Cylinder area effect")

                    Label("Cube", systemImage: "cube")
                        .tag(Tool.effect(.cube))
                        .help("Add a Cube area effect")

                    Label("Line", systemImage: "line.diagonal")
                        .tag(Tool.effect(.line))
                        .help("Add a Line area effect")

                    Label("Line of Sight", systemImage: "eye")
                        .tag(Tool.effect(.lineOfSight))
                        .help("Add a Line of Sight area effect")

                    Label("Cone", systemImage: "cone")
                        .tag(Tool.effect(.cone))
                        .help("Add a Cone area effect")
                }
                .pickerStyle(.segmented)
            }

            ToolbarSpacer()

            ToolbarItemGroup(placement: .automatic) {
                Button {
                    dungeon.camera[.dungeonMaster].zoomOut()
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .help("Zoom Out")

                Button {
                    dungeon.camera[.dungeonMaster].isActualSize = true
                } label: {
                    Label("Actual Size", systemImage: "1.magnifyingglass")
                }
                .help("Actual Size")
                .disabled(dungeon.camera[.dungeonMaster].isActualSize)

                Button {
                    dungeon.camera[.dungeonMaster].zoomIn()
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .help("Zoom In")
            }
        }
        .toolbarBackground(.hidden, for: .automatic)
        .fileImporter(isPresented: $showMapImporter,
                      allowedContentTypes: [.image, .movie])
        { result in
            switch result {
            case let .success(url):
                // FIXME: Don't crash here
                do {
                    try dungeon.addMap(fromSecurityScopedResource: url)
                } catch {
                    fatalError("Error: \(error.localizedDescription)")
                }
            case let .failure(error):
                // FIXME: Don't crash here
                fatalError("Error: \(error.localizedDescription)")
            }
        }
        .importTask()
        .focusedSceneObject(dungeon)
        .focusedSceneValue(session)
        .focusedSceneValue(\.camera, $dungeon.camera[.dungeonMaster])
        .focusedSceneValue(\.role, .dungeonMaster)
        .focusedSceneValue(\.selectedTool, $selectedTool)
        .focusedSceneValue(\.showMapImporter, $showMapImporter)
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

#Preview {
    @Previewable @StateObject var dungeon = Dungeon()
    DungeonMasterView(dungeon: dungeon)
}
