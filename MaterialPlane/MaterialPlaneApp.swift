//
//  MaterialPlaneApp.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftUI

extension FocusedValues {
    @Entry var dungeon: Dungeon?
    @Entry var viewport: Viewport?
}

@main
struct MaterialPlaneApp: App {
    @State private var screenManager = ScreenManager.shared

    @Environment(\.openWindow) private var openWindow

    @FocusedValue(\.dungeon) private var focusedDungeon: Dungeon?
    @FocusedValue(\.viewport) private var focusedViewport: Viewport?

    var body: some Scene {
        WindowGroup(id: "dungeon-master", for: Dungeon.ID.self) { $dungeonID in
            DungeonMasterView(dungeon: Dungeon.from(id: dungeonID))
                .environment(screenManager)
        } defaultValue: {
            Dungeon().id
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            CommandGroup(after: .sidebar) {
                Button {
                    focusedViewport?.rotation -= .pi / 4
                } label: {
                    HStack {
                        Label("Rotate Left", systemImage: "rotate.left")
                    }
                }
                .keyboardShortcut("L")

                Button {
                    focusedViewport?.rotation += .pi / 4
                } label: {
                    HStack {
                        Label("Rotate Right", systemImage: "rotate.right")
                    }
                }
                .keyboardShortcut("R")

                Divider()

                Button {
                    focusedViewport?.zoomToActualSize()
                } label: {
                    HStack {
                        if focusedViewport?.isActualSize ?? false {
                            Image(systemName: "checkmark")
                        }
                        Label("Actual Size", systemImage: "1.magnifyingglass")
                    }
                }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(focusedViewport?.isActualSize ?? true)

                Button {
                    focusedViewport?.zoomToFit()
                } label: {
                    HStack {
                        if focusedViewport?.isFitted ?? false {
                            Image(systemName: "checkmark")
                        }
                        Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                    }
                }
                .keyboardShortcut("9", modifiers: .command)
                .disabled(focusedViewport?.isFitted ?? true)

                Button {
                    focusedViewport?.zoomIn()
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(focusedViewport == nil)

                Button {
                    focusedViewport?.zoomOut()
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(focusedViewport == nil)

                Divider()

                ScreenMenu(screenManager: screenManager) {
                    PlayerView(dungeon: focusedDungeon!)
                }
                .disabled(focusedDungeon == nil)

                Button {
                    openWindow(id: "player", value: focusedDungeon!.id)
                } label: {
                    Text("Player Window")
                }
                .keyboardShortcut("n", modifiers: [.shift, .command])
                .disabled(focusedDungeon == nil)
            }
        }

        WindowGroup(id: "player", for: Dungeon.ID.self) { $dungeonID in
            if let dungeonID {
                PlayerView(dungeon: Dungeon.from(id: dungeonID))
            } else {
                Text("No dungeon selected")
            }
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commandsRemoved()
    }
}
