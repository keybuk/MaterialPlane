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

    @FocusedValue(\.dungeon) private var focusedDungeon: Dungeon?
    @FocusedValue(\.viewport) private var focusedViewport: Viewport?

    var body: some Scene {
        WindowGroup("Dungeon Master", id: "dungeon-master", for: Dungeon.ID.self) { $dungeonID in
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
            }
        }

        WindowGroup("Player", id: "player", for: Dungeon.ID.self) { $dungeonID in
            PlayerView(dungeon: Dungeon.from(id: dungeonID))
        } defaultValue: {
            // FIXME: Making up a new Dungeon just for a Player.
            (focusedDungeon ?? Dungeon()).id
        }

        .windowToolbarStyle(.unified(showsTitle: false))
        .keyboardShortcut("n", modifiers: [.option, .command])
    }
}
