//
//  PlayerScreenView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerScreenView: View {
    @State var camera = Camera()

    var body: some View {
        DungeonSceneRepresentable(camera: camera)
    }
}

#Preview {
    PlayerScreenView()
}
