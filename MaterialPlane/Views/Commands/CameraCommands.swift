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
                    dungeon?.cameras.player.rotateLeft()
                } label: {
                    Label("Rotate Player View Left", systemImage: "rotate.left")
                }
                .disabled(dungeon?.cameras.player == nil)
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
                    dungeon?.cameras.player.rotateRight()
                } label: {
                    Label("Rotate Player View Right", systemImage: "rotate.right")
                }
                .disabled(dungeon?.cameras.player == nil)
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
                Toggle(isOn: $dungeon?.cameras.player.isActualSize ?? .constant(false)) {
                    Label("Actual Size Player View", systemImage: "1.magnifyingglass")
                }
                .disabled(
                    dungeon?.cameras.player.actualSizeScale.min ?? 0 == 0
                        || dungeon?.cameras.player.isActualSize ?? true,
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
                Toggle(isOn: $dungeon?.cameras.player.isFitted ?? .constant(false)) {
                    Label("Zoom Player View to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                }
                .disabled(
                    dungeon?.cameras.player.fittedScale.min ?? 0 == 0
                        || dungeon?.cameras.player.isFitted ?? true,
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
                    dungeon?.cameras.player.zoomIn()
                } label: {
                    Label("Zoom Player View In", systemImage: "plus.magnifyingglass")
                }
                .disabled(dungeon?.cameras.player == nil)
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
                    dungeon?.cameras.player.zoomOut()
                } label: {
                    Label("Zoom Player View Out", systemImage: "minus.magnifyingglass")
                }
                .disabled(dungeon?.cameras.player == nil)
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
                Toggle(isOn: $dungeon?.cameras.player.isSelected ?? .constant(false)) {
                    Label("Zoom Player View to Selection", systemImage: "text.magnifyingglass")
                }
                .disabled(
                    dungeon?.cameras.player.selectedScale.min ?? 0 == 0
                        || dungeon?.cameras.player.isSelected ?? true
                        || dungeon?.selection.isEmpty ?? true,
                )
            }

            Divider()
        }
    }
}
