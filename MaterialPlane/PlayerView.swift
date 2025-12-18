//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    @State var camera = Camera()

    let dungeon: Dungeon

    var body: some View {
        DungeonView(dungeon: dungeon, camera: camera)
    }
}

#Preview {
    PlayerView(dungeon: Dungeon.world)
}
