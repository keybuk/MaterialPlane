//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    @State var camera = Camera()

    var dungeon: Dungeon

    var body: some View {
        DungeonView(camera: camera)
    }
}

#Preview {
    PlayerView(dungeon: Dungeon.world)
}
