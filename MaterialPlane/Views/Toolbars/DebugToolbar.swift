//
//  DebugToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/31/26.
//

#if DEBUG
import SwiftUI

struct DebugToolbar: ToolbarContent {
    @Binding var camera: Camera

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Menu {
                Toggle(isOn: $camera.debugOptions[.sceneCenter]) {
                    Text("Show Scene Center")
                }

                Toggle(isOn: $camera.debugOptions[.cameraCenter]) {
                    Text("Show Camera Center")
                }

                Toggle(isOn: $camera.debugOptions[.mapBounds]) {
                    Text("Show Map Bounds")
                }

                Toggle(isOn: $camera.debugOptions[.tokenBounds]) {
                    Text("Show Token Bounds")
                }

                Divider()

                Toggle(isOn: $camera.debugOptions[.visionSpike]) {
                    Text("Vision Spike")
                }

                Toggle(isOn: $camera.debugOptions[.metalRenderer]) {
                    Text("Metal Renderer")
                }
            } label: {
                Label("Debug", systemImage: "ladybug")
            }
        }
    }
}

#Preview {
    @Previewable @State var camera = Camera()
    NavigationView {}
        .toolbar {
            DebugToolbar(camera: $camera)
        }
}
#endif
