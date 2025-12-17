//
//  DungeonView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftUI

struct DungeonView: View {
    @Environment(PlayerScreenController.self) var playerScreenController
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                DungeonSceneRepresentable(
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
        .toolbar {
            ToolbarItem(placement: .automatic) {
                PlayerScreenMenu(playerScreenController: playerScreenController)
            }
        }
        .toolbarBackground(.hidden, for: .windowToolbar)
    }
}

#Preview {
    DungeonView()
        .environment(PlayerScreenController.shared)
}
