//
//  ContentView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/13/25.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var playerScreenController: PlayerScreenController
    
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Hello, world!")
        }
        .padding()
        .toolbar {
            ToolbarItem(placement: .automatic) {
                PlayerScreenMenu(playerScreenController: playerScreenController)
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(PlayerScreenController.shared)
}
