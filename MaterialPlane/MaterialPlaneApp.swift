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
        WindowGroup {
            ContentView()
                .environmentObject(playerScreenController)
        }
        .commands {
            CommandGroup(after: .sidebar) {
                PlayerScreenMenu(playerScreenController: playerScreenController)
            }
        }
    }
}
