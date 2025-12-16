//
//  PlayerScreenView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SpriteKit
import SwiftUI

struct PlayerScreenView: View {
    var body: some View {
        SpriteView(scene: DungeonScene())
    }
}

#Preview {
    PlayerScreenView()
}
