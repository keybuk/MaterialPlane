//
//  DungeonView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SpriteKit
import SwiftUI

struct DungeonView: View {
    @EnvironmentObject var playerScreenController: PlayerScreenController
    
    var body: some View {
        SpriteView(scene: DungeonScene())
        .toolbar {
            ToolbarItem(placement: .automatic) {
                PlayerScreenMenu(playerScreenController: playerScreenController)
            }
        }
    }
}

#Preview {
    DungeonView()
        .environmentObject(PlayerScreenController.shared)
}
