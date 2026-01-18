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
    @Environment(\.undoManager) private var undoManager
    @Environment(ScreenManager.self) private var screenManager

    @Binding var dungeon: Dungeon

    @State private var editor = Editor()

    @State private var showSidebar: NavigationSplitViewVisibility = .all
    @State private var showInspector: Bool = true

    @State private var creatureSearchText: String = ""

    var body: some View {
        NavigationSplitView(columnVisibility: $showSidebar) {
            CreatureList(searchText: creatureSearchText)
                .searchable(text: $creatureSearchText, placement: .sidebar)
                .navigationSplitViewColumnWidth(ideal: 256)
                .environment(\.dungeon, $dungeon)
        } detail: {
            GeometryReader { geometry in
                DungeonView(dungeon: $dungeon,
                            editor: editor,
                            insets: geometry.safeAreaInsets.edges([.leading, .trailing]))
                    .ignoresSafeArea(edges: [.leading, .trailing])
                    .focusedSceneValue(\.dungeon, $dungeon)
                    .focusedSceneValue(\.editor, editor)
            }
        }
        .inspector(isPresented: $showInspector) {
            Text("Inspector")
                .toolbar {
                    Button {
                        showInspector.toggle()
                    } label: {
                        Label("Show Inspector", systemImage: "sidebar.right")
                    }
                }
                .environment(\.dungeon, $dungeon)
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Picker("Tools", selection: $editor.tool) {
                    Label("Select", systemImage: "pointer.arrow")
                        .tag(Editor.Tool.select)
                        .help("Select Tokens")

                    Label("Hand", systemImage: "hand.raised.fill")
                        .tag(Editor.Tool.hand)
                        .help("Pan The Map")

                    Label("Grid", systemImage: "grid")
                        .tag(Editor.Tool.grid)
                        .help("Scale Map to Grid")

                    Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                        .tag(Editor.Tool.room)
                        .help("Create Rooms")

                    Label("Measure", systemImage: "ruler.fill")
                        .tag(Editor.Tool.measure)
                        .help("Measure Distances")
                }
                .pickerStyle(.segmented)

                Picker("Area of Effect", selection: $editor.tool) {
                    Label("Sphere", systemImage: "circle")
                        .tag(Editor.Tool.effect(.sphere))
                        .help("Add a Sphere area effect")

                    Label("Emanation", systemImage: "smallcircle.filled.circle")
                        .tag(Editor.Tool.effect(.emanation))
                        .help("Add an Emanation area effect")

                    Label("Cylinder", systemImage: "cylinder")
                        .tag(Editor.Tool.effect(.cylinder))
                        .help("Add a Cylinder area effect")

                    Label("Cube", systemImage: "cube")
                        .tag(Editor.Tool.effect(.cube))
                        .help("Add a Cube area effect")

                    Label("Line", systemImage: "line.diagonal")
                        .tag(Editor.Tool.effect(.line))
                        .help("Add a Line area effect")

                    Label("Line of Sight", systemImage: "eye")
                        .tag(Editor.Tool.effect(.lineOfSight))
                        .help("Add a Line of Sight area effect")

                    Label("Cone", systemImage: "cone")
                        .tag(Editor.Tool.effect(.cone))
                        .help("Add a Cone area effect")
                }
                .pickerStyle(.segmented)
            } label: {
                Text("Tools")
            }

            ToolbarItem {
                Spacer()
            }

            ToolbarItemGroup(placement: .automatic) {
                Button {
                    editor.zoomOut()
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .help("Zoom Out")

                Button {
                    editor.zoomToActualSize()
                } label: {
                    Label("Actual Size", systemImage: "1.magnifyingglass")
                }
                .help("Actual Size")
                .disabled(editor.isActualSize)

                Button {
                    editor.zoomIn()
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .help("Zoom In")
            }

            ToolbarItemGroup(placement: .automatic) {
                ScreenMenu(screenManager: screenManager) {
                    PlayerView(dungeon: $dungeon)
                }

                Toggle(isOn: $editor.showPlayerScreen) {
                    Label("Show Player Screen", systemImage: "eye.square")
                }
                .disabled(screenManager.activeScreens.isEmpty)
            }
        }
        .fileImporter(isPresented: $editor.showMapImporter,
                      allowedContentTypes: [.image, .movie])
        { result in
            switch result {
            case let .success(url):
                addMap(fromSecurityScopedResource: url, to: dungeon)
            case let .failure(error):
                // FIXME: Don't crash here
                fatalError("Error: \(error.localizedDescription)")
            }
        }
        .importTask()
    }

    func addMap(id: Map.ID? = nil, fromSecurityScopedResource url: URL, to dungeon: Dungeon) {
        // FIXME: Operates entirely on dungeon, with an UndoManager; but we don't have scene here.
        let map = if let id {
            try! dungeon.addMap(id: id, fromSecurityScopedResource: url)
        } else {
            try! dungeon.addMap(fromSecurityScopedResource: url)
        }

        undoManager?.registerUndo(withTarget: dungeon) { dungeon in
            removeMap(fromSecurityScopedResource: url, map: map, from: dungeon)
        }
        undoManager?.setActionName("Import Map")
    }

    func removeMap(fromSecurityScopedResource url: URL, map: Map, from dungeon: Dungeon) {
        // FIXME: Operates entirely on dungeon, with an UndoManager; but we don't have scene here.
        try! dungeon.removeMap(map)

        undoManager?.registerUndo(withTarget: dungeon) { dungeon in
            addMap(id: map.id, fromSecurityScopedResource: url, to: dungeon)
        }
        undoManager?.setActionName("Import Map")
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    DungeonMasterView(dungeon: $dungeon)
        .environment(ScreenManager.shared)
}
