//
//  CameraCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct CameraCommands: Commands {
    @FocusedBinding(\.camera) private var camera
    @FocusedObject private var dungeon: Dungeon?

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Divider()

            Button {
                camera?.rotateLeft()
            } label: {
                Label("Rotate Left", systemImage: "rotate.left")
            }
            .disabled(camera == nil)
            .keyboardShortcut("[")
            .modifierKeyAlternate(.control) {
                Button {
                    dungeon?.camera[.player].rotateLeft()
                } label: {
                    Label("Rotate Player View Left", systemImage: "rotate.left")
                }
                .disabled(dungeon?.camera[.player] == nil)
            }

            Button {
                camera?.rotateRight()
            } label: {
                Label("Rotate Right", systemImage: "rotate.right")
            }
            .disabled(camera == nil)
            .keyboardShortcut("]")
            .modifierKeyAlternate(.control) {
                Button {
                    dungeon?.camera[.player].rotateRight()
                } label: {
                    Label("Rotate Player View Right", systemImage: "rotate.right")
                }
                .disabled(dungeon?.camera[.player] == nil)
            }

            Divider()

            Toggle(isOn: Binding($camera)?.isActualSize ?? .constant(false)) {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .disabled(
                camera?.actualSizeScale.min ?? 0 == 0
                    || camera?.isActualSize ?? true,
            )
            .keyboardShortcut("0")
            .modifierKeyAlternate(.control) {
                Toggle(isOn: $dungeon?.camera[.player].isActualSize ?? .constant(false)) {
                    Label("Actual Size Player View", systemImage: "1.magnifyingglass")
                }
                .disabled(
                    dungeon?.camera[.player].actualSizeScale.min ?? 0 == 0
                        || dungeon?.camera[.player].isActualSize ?? true,
                )
            }

            Toggle(isOn: Binding($camera)?.isFitted ?? .constant(false)) {
                Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
            }
            .disabled(
                camera?.fittedScale.min ?? 0 == 0
                    || camera?.isFitted ?? true,
            )
            .keyboardShortcut("9")
            .modifierKeyAlternate(.control) {
                Toggle(isOn: $dungeon?.camera[.player].isFitted ?? .constant(false)) {
                    Label("Zoom Player View to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                }
                .disabled(
                    dungeon?.camera[.player].fittedScale.min ?? 0 == 0
                        || dungeon?.camera[.player].isFitted ?? true,
                )
            }

            Button {
                camera?.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .disabled(camera == nil)
            .keyboardShortcut("+")
            .modifierKeyAlternate(.control) {
                Button {
                    dungeon?.camera[.player].zoomIn()
                } label: {
                    Label("Zoom Player View In", systemImage: "plus.magnifyingglass")
                }
                .disabled(dungeon?.camera[.player] == nil)
                .keyboardShortcut("=", modifiers: [.control, .command])
            }

            Button {
                camera?.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .disabled(camera == nil)
            .keyboardShortcut("-")
            .modifierKeyAlternate(.control) {
                Button {
                    dungeon?.camera[.player].zoomOut()
                } label: {
                    Label("Zoom Player View Out", systemImage: "minus.magnifyingglass")
                }
                .disabled(dungeon?.camera[.player] == nil)
            }

            Toggle(isOn: Binding($camera)?.isSelected ?? .constant(false)) {
                Label("Zoom to Selection", systemImage: "text.magnifyingglass")
            }
            .disabled(
                camera?.selectedScale.min ?? 0 == 0
                    || camera?.isSelected ?? true
                    || dungeon?.selection.isEmpty ?? true,
            )
            .keyboardShortcut("8", modifiers: [.shift, .command])
            .modifierKeyAlternate(.control) {
                Toggle(isOn: $dungeon?.camera[.player].isSelected ?? .constant(false)) {
                    Label("Zoom Player View to Selection", systemImage: "text.magnifyingglass")
                }
                .disabled(
                    dungeon?.camera[.player].selectedScale.min ?? 0 == 0
                        || dungeon?.camera[.player].isSelected ?? true
                        || dungeon?.selection.isEmpty ?? true,
                )
            }

            Divider()
        }
    }
}
