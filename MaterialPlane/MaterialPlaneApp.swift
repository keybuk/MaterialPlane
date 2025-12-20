//
//  MaterialPlaneApp.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftUI

extension FocusedValues {
    @Entry var camera: Camera?
    @Entry var dungeon: Dungeon?
}

@main
struct MaterialPlaneApp: App {
    @State private var screenManager = ScreenManager.shared

    @FocusedValue(\.camera) private var focusedCamera: Camera?
    @FocusedValue(\.dungeon) private var focusedDungeon: Dungeon?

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
                    focusedCamera?.scale = 1.0
                } label: {
                    HStack {
                        if let focusedCamera, abs(focusedCamera.scale - 1.0) < 0.01 {
                            Image(systemName: "checkmark")
                        }
                        Label("Actual Size", systemImage: "1.magnifyingglass")
                    }
                }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(focusedCamera == nil || abs(focusedCamera!.scale - 1.0) < 0.01)

                Button {
                    if let focusedCamera {
                        focusedCamera.scale *= focusedCamera.scaleFactor
                    }
                } label: {
                    Label("Zoom In", systemImage: "plus.magnifyingglass")
                }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(focusedCamera == nil)

                Button {
                    if let focusedCamera {
                        focusedCamera.scale /= focusedCamera.scaleFactor
                    }
                } label: {
                    Label("Zoom Out", systemImage: "minus.magnifyingglass")
                }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(focusedCamera == nil)

                Divider()

                // FIXME: Making up a new Dungeon just for a Player.
                ScreenMenu(screenManager: screenManager, dungeon: focusedDungeon ?? Dungeon())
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
