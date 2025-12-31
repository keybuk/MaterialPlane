//
//  ViewCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct ViewCommands: Commands {
    @FocusedValue(\.editor) private var editor: Editor?

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Divider()

            Button {
                editor?.rotateLeft()
            } label: {
                HStack {
                    Label("Rotate Left", systemImage: "rotate.left")
                }
            }
            .disabled(editor == nil)

            Button {
                editor?.rotateRight()
            } label: {
                HStack {
                    Label("Rotate Right", systemImage: "rotate.right")
                }
            }
            .disabled(editor == nil)

            Divider()

            Toggle(isOn: Binding(get: {
                editor?.isActualSize ?? false
            }, set: { _ in
                editor?.zoomToActualSize()
            })) {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(editor?.isActualSize ?? true)

            Toggle(isOn: Binding(get: {
                editor?.isFitted ?? false
            }, set: { _ in
                editor?.zoomToFit()
            })) {
                Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
            }
            .keyboardShortcut("9", modifiers: .command)
            .disabled(editor?.isFitted ?? true)

            Button {
                editor?.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .keyboardShortcut("+", modifiers: .command)
            .disabled(editor == nil)

            Button {
                editor?.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(editor == nil)

            Divider()
        }
    }
}
