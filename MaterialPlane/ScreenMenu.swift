//
//  ScreenMenu.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct ScreenMenu: View {
    @State var screenManager: ScreenManager

    let dungeon: Dungeon

    var body: some View {
        Menu {
            ForEach(screenManager.availableScreens, id: \.self) { screen in
                Toggle(isOn: Binding(
                    get: { screenManager.activeScreens.contains(screen) },
                    set: { isActive in
                        if isActive {
                            screenManager.activateScreen(on: screen) {
                                PlayerView(dungeon: dungeon)
                            }
                        } else {
                            screenManager.deactivateScreen(on: screen)
                        }
                    }
                )) {
                    Text(screen.localizedName)
                }
            }
            if screenManager.availableScreens.isEmpty {
                Text("No screens available")
            }
        } label: {
            Label("Player Screen", systemImage: "display")
        }
        .disabled(screenManager.availableScreens.isEmpty)
    }
}
