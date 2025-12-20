//
//  PlayerView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerView: View {
    let dungeon: Dungeon
    @State var camera = Camera()

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                DungeonView(dungeon: dungeon, camera: camera)
                    .contentShape(
                        Rectangle()
                            .offset(x: 0, y: geometry.safeAreaInsets.top)
                    )

                LinearGradient(
                    colors: [
                        Color.black.opacity(2/3),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: geometry.safeAreaInsets.top)
            }
            .ignoresSafeArea()
        }
        .toolbarBackground(.hidden, for: .windowToolbar)
        .focusedValue(\.camera, camera)
        .focusedValue(\.dungeon, dungeon)
    }
}

#Preview {
    PlayerView(dungeon: Dungeon.world)
}
