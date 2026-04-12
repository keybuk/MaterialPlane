//
//  CameraCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct CameraCommands: Commands {
    @FocusedBinding(\.editor) private var editor
    @FocusedValue(Dungeon.self) private var dungeon

    var body: some Commands {
        let camera: Binding<Camera?> = Binding {
            if let dungeon, let role = editor?.role {
                dungeon.camera[role]
            } else {
                nil
            }
        } set: { newValue in
            if let dungeon, let role = editor?.role, let newValue {
                dungeon.camera[role] = newValue
            }
        }

        CommandGroup(after: .sidebar) {
            Divider()

            Button {
                camera.wrappedValue?.rotateLeft()
            } label: {
                HStack {
                    Label("Rotate Left", systemImage: "rotate.left")
                }
            }
            .disabled(camera.wrappedValue == nil)

            Button {
                camera.wrappedValue?.rotateRight()
            } label: {
                HStack {
                    Label("Rotate Right", systemImage: "rotate.right")
                }
            }
            .disabled(camera.wrappedValue == nil)

            Divider()

            Toggle(isOn: Binding(camera)?.isActualSize ?? .constant(false)) {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(
                camera.wrappedValue?.actualSizeScale.min ?? 0 == 0
                    || camera.wrappedValue?.isActualSize ?? true,
            )

            Toggle(isOn: Binding(camera)?.isFitted ?? .constant(false)) {
                Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
            }
            .keyboardShortcut("9", modifiers: .command)
            .disabled(
                camera.wrappedValue?.fittedScale.min ?? 0 == 0
                    || camera.wrappedValue?.isFitted ?? true,
            )

            Button {
                camera.wrappedValue?.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .keyboardShortcut("+", modifiers: .command)
            .disabled(camera.wrappedValue == nil)

            Button {
                camera.wrappedValue?.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(camera.wrappedValue == nil)

            Toggle(isOn: Binding(camera)?.isSelected ?? .constant(false)) {
                Label("Zoom to Selection", systemImage: "text.magnifyingglass")
            }
            .keyboardShortcut("8", modifiers: [.shift, .command])
            .disabled(
                camera.wrappedValue?.selectedScale.min ?? 0 == 0
                    || camera.wrappedValue?.isSelected ?? true
                    || dungeon?.selection.isEmpty ?? true,
            )

            Divider()
        }
    }
}
