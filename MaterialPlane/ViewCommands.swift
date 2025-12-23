//
//  ViewCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct ViewCommands: Commands {
    @FocusedValue(\.viewport) private var viewport: Viewport?

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Divider()
            
            Button {
                viewport?.rotation -= .pi / 4
            } label: {
                HStack {
                    Label("Rotate Left", systemImage: "rotate.left")
                }
            }

            Button {
                viewport?.rotation += .pi / 4
            } label: {
                HStack {
                    Label("Rotate Right", systemImage: "rotate.right")
                }
            }

            Divider()

            Toggle(isOn: Binding(get: {
                viewport?.isActualSize ?? false
            }, set: { _ in
                viewport?.zoomToActualSize()
            })) {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(viewport?.isActualSize ?? true)

            Toggle(isOn: Binding(get: {
                viewport?.isFitted ?? false
            }, set: { _ in
                viewport?.zoomToFit()
            })) {
                Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
            }
            .keyboardShortcut("9", modifiers: .command)
            .disabled(viewport?.isFitted ?? true)

            Button {
                viewport?.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .keyboardShortcut("+", modifiers: .command)
            .disabled(viewport == nil)
            
            Button {
                viewport?.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(viewport == nil)

            Divider()
        }
    }
}
