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
                    if let focusedViewport {
                        focusedViewport.scale = 1.0
                    }
                } label: {
                    HStack {
                        if let focusedViewport,
                           abs(focusedViewport.scale - 1.0) < 0.01
                        {
                            Image(systemName: "checkmark")
                        }
                        Label("Actual Size", systemImage: "1.magnifyingglass")
                    }
                }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(focusedViewport == nil || abs(focusedViewport!.scale - 1.0) < 0.01)

                Button {
                    if let focusedViewport {
                        focusedViewport.scale *= focusedViewport.scaleFactor
                    }
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(focusedViewport == nil)

                Button {
                    if let focusedViewport {
                        focusedViewport.scale /= focusedViewport.scaleFactor
                    }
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
