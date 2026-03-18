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
    @Environment(ScreenManager.self) private var screenManager

    @ObservedObject var dungeon: Dungeon
    @SceneStorage("DungeonMasterView.session") private var session = Session()

    @State private var selectedTool = Tool.select
    @State private var showInspector: Bool = true
    @State private var showMapImporter: Bool = false
    @State private var showPlayerScreen: Bool = false
    @State private var showSidebar: NavigationSplitViewVisibility = .all

    @State private var creatureSearchText: String = ""

    var body: some View {
        let camera = Binding {
            dungeon.camera[.dungeonMaster]!
        } set: {
            dungeon.camera[.dungeonMaster] = $0
        }

        NavigationSplitView(columnVisibility: $showSidebar) {
            CreatureList(searchText: creatureSearchText)
                .searchable(text: $creatureSearchText, placement: .sidebar)
                .navigationSplitViewColumnWidth(ideal: 250)
        } detail: {
            GeometryReader { geometry in
                DungeonView(dungeon: dungeon,
                            role: .dungeonMaster,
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
                    camera.wrappedValue.zoomOut()
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .help("Zoom Out")

                Button {
                    camera.wrappedValue.isActualSize = true
                } label: {
                    Label("Actual Size", systemImage: "1.magnifyingglass")
                }
                .help("Actual Size")
                .disabled(camera.wrappedValue.isActualSize)

                Button {
                    camera.wrappedValue.zoomIn()
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .help("Zoom In")
            }

            ToolbarItemGroup(placement: .automatic) {
                ScreenMenu(screenManager: screenManager) {
                    PlayerView(session: session, dungeon: dungeon)
                }

                Toggle(isOn: $showPlayerScreen) {
                    Label("Show Player Screen", systemImage: "eye.square")
                }
                .disabled(screenManager.activeScreens.isEmpty)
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
        .focusedSceneValue(\.camera, camera)
        .focusedSceneValue(\.selectedTool, $selectedTool)
        .focusedSceneValue(\.showMapImporter, $showMapImporter)
        .focusedSceneValue(\.showPlayerScreen, $showPlayerScreen)
        .onChange(of: ObjectIdentifier(dungeon), initial: true) { _, _ in
            print("💾 Dungeon Master")
            print("session = \(session.id)")
            print("dungeon ← \(Unmanaged.passUnretained(dungeon).toOpaque())")
            session.dungeon = dungeon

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
        .onDisappear {
            // Close the player window too.
            dismissWindow(id: "player", value: session.id)
        }
    }
}

#Preview {
    @Previewable @StateObject var dungeon = Dungeon()
    DungeonMasterView(dungeon: dungeon)
        .environment(ScreenManager.shared)
}
