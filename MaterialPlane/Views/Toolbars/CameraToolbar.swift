//
//  CameraToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI

struct CameraToolbar: ToolbarContent {
    @Binding var camera: Camera

    var body: some ToolbarContent {
        // .primaryAction is placed on the right of the view, and is hidden to make room for .principal and
        // .secondaryAction
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                camera.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .help("Zoom Out")

            Button {
                camera.isActualSize = true
            } label: {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .help("Actual Size")
            .disabled(camera.isActualSize)

            Button {
                camera.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .help("Zoom In")
        }
    }
}

#Preview {
    @Previewable @State var camera = Camera()
    NavigationView {}
        .toolbar {
            CameraToolbar(camera: $camera)
        }
}
