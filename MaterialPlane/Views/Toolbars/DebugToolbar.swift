//
//  DebugToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/31/26.
//

#if DEBUG
import SwiftUI

/// Toolbar menu of a camera's debugging overlays.
struct DebugToolbar: ToolbarContent {
    /// Camera modified by the toolbar buttons.
    @Binding private var camera: Camera

    /// Initialize a toolbar that modifies a camera.
    ///
    /// - Parameter camera: Binding to the camera to modify.
    init(camera: Binding<Camera>) {
        _camera = camera
    }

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
