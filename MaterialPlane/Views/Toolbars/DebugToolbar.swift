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

                Toggle(isOn: $camera.debugOptions[.showVision]) {
                    Text("Show Vision")
                }

                Toggle(isOn: $camera.debugOptions[.showFogOfWar]) {
                    Text("Show Fog of War")
                }

                Toggle(isOn: $camera.debugOptions[.showShaderInput]) {
                    Text("Show Shader Input")
                }

                Toggle(isOn: $camera.debugOptions[.renderFogOfWar]) {
                    Text("Render Fog of War")
                }

                Toggle(isOn: $camera.debugOptions[.renderDimLight]) {
                    Text("Render Dim Light")
                }

                Toggle(isOn: $camera.debugOptions[.renderBrightLight]) {
                    Text("Render Bright Light")
                }

                Toggle(isOn: $camera.debugOptions[.renderVision]) {
                    Text("Render Vision")
                }

                Divider()

                Toggle(isOn: $camera.debugOptions[.resetFogOfWar]) {
                    Text("Reset Fog of War")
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
