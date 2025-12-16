//
//  PlayerScreenMenu.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerScreenMenu: View {
    @ObservedObject var playerScreenController: PlayerScreenController
    
    var body: some View {
        Menu {
            ForEach(playerScreenController.availableScreens, id: \.self) { screen in
                Toggle(isOn: Binding(
                    get: { playerScreenController.activeScreens.contains(screen) },
                    set: { isActive in
                        if isActive {
                            playerScreenController.activateScreen(on: screen)
                        } else {
                            playerScreenController.deactivateScreen(on: screen)
                        }
                    }
                )) {
                    Text(screen.localizedName)
                }
            }
            if playerScreenController.availableScreens.isEmpty {
                Text("No screens available")
            }
        } label: {
            Label("Player Screen", systemImage: "display")
        }
        .disabled(playerScreenController.availableScreens.isEmpty)
    }
}
