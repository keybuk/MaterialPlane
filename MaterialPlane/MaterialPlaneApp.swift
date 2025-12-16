//
//  MaterialPlaneApp.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftUI

@main
struct MaterialPlaneApp: App {
    @StateObject private var playerScreenController = PlayerScreenController.shared
    
    var body: some Scene {
        WindowGroup("Dungeon Master", id: "dungeon-master") {
            DungeonView()
                .environmentObject(playerScreenController)
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            CommandGroup(after: .sidebar) {
                PlayerScreenMenu(playerScreenController: playerScreenController)
            }
        }
        
        WindowGroup("Player", id: "player") {
            PlayerScreenView()
        }
    }
}
