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

    @ObservedObject var document: DungeonDocument

    @State private var editor = Editor()

    @State private var showSidebar: NavigationSplitViewVisibility = .all
    @State private var showInspector: Bool = true

    @State private var creatureSearchText: String = ""

    var body: some View {
        NavigationSplitView(columnVisibility: $showSidebar) {
            CreatureList(searchText: creatureSearchText)
                .searchable(text: $creatureSearchText, placement: .sidebar)
                .navigationSplitViewColumnWidth(ideal: 256)
        } detail: {
            GeometryReader { geometry in
                DungeonView(dungeon: $document.dungeon,
                            camera: $document.camera,
                            editor: editor,
                            insets: geometry.safeAreaInsets.edges([.leading, .trailing]))
                    .ignoresSafeArea(edges: [.leading, .trailing])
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
                    document.camera.zoomOut()
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .help("Zoom Out")

                Button {
                    document.camera.isActualSize = true
                } label: {
                    Label("Actual Size", systemImage: "1.magnifyingglass")
                }
                .help("Actual Size")
                .disabled(document.camera.isActualSize)

                Button {
                    document.camera.zoomIn()
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .help("Zoom In")
            }

            ToolbarItemGroup(placement: .automatic) {
                ScreenMenu(screenManager: screenManager) {
                    PlayerView(dungeon: $document.dungeon)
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
                // FIXME: Don't crash here
                do {
                    try document.dungeon.addMap(fromSecurityScopedResource: url)
                } catch {
                    fatalError("Error: \(error.localizedDescription)")
                }
            case let .failure(error):
                // FIXME: Don't crash here
                fatalError("Error: \(error.localizedDescription)")
            }
        }
        .importTask()
        .environment(\.dungeon, $document.dungeon)
        .focusedSceneValue(\.camera, $document.camera)
        .focusedSceneValue(\.dungeon, $document.dungeon)
        .focusedSceneValue(\.editor, editor)
        .onChange(of: undoManager, initial: true) { _, newValue in
            // In the AppKit world, DungeonDocument (as an NSDocument subclass) would have an undoManager already;
            // but in SwiftUI we have to obtain it from the Environment (where it's placed because we use Document).
            document.dungeon.undoManager = newValue
        }
    }
}

#Preview {
    @Previewable @StateObject var document = DungeonDocument()
    DungeonMasterView(document: document)
        .environment(ScreenManager.shared)
}
