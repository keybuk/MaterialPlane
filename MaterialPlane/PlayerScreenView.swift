//
//  PlayerScreenView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

struct PlayerScreenView: View {
    var body: some View {
        ZStack {
            Color.black
            
            Text("Material Plane")
                .font(.largeTitle)
                .foregroundStyle(.white)
        }
    }
}

#Preview {
    PlayerScreenView()
}
