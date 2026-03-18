//
//  ViewCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct ViewCommands: Commands {
    @FocusedBinding(\.camera) private var camera
    @FocusedBinding(\.dungeon) private var dungeon

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Divider()

            Button {
                camera?.rotateLeft()
            } label: {
                HStack {
                    Label("Rotate Left", systemImage: "rotate.left")
                }
            }
            .disabled(camera == nil)

            Button {
                camera?.rotateRight()
            } label: {
                HStack {
                    Label("Rotate Right", systemImage: "rotate.right")
                }
            }
            .disabled(camera == nil)

            Divider()

            Toggle(isOn: Binding($camera)?.isActualSize ?? .constant(false)) {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(
                camera?.actualSizeScale.min ?? 0 == 0
                    || camera?.isActualSize ?? true,
            )

            Toggle(isOn: Binding($camera)?.isFitted ?? .constant(false)) {
                Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
            }
            .keyboardShortcut("9", modifiers: .command)
            .disabled(
                camera?.fittedScale.min ?? 0 == 0
                    || camera?.isFitted ?? true,
            )

            Button {
                camera?.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .keyboardShortcut("+", modifiers: .command)
            .disabled(camera == nil)

            Button {
                camera?.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(camera == nil)

            Toggle(isOn: Binding($camera)?.isSelected ?? .constant(false)) {
                Label("Zoom to Selection", systemImage: "text.magnifyingglass")
            }
            .keyboardShortcut("8", modifiers: [.shift, .command])
            .disabled(
                camera?.selectedScale.min ?? 0 == 0
                    || camera?.isSelected ?? true
                    || dungeon?.selectedTokens.isEmpty ?? true,
            )

            Divider()
        }
    }
}
