//
//  CameraCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct CameraCommands: Commands {
    @FocusedBinding(\.camera) private var camera
    @FocusedBinding(\.playerCamera) private var playerCamera
    @FocusedValue(Dungeon.self) private var dungeon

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
                    playerCamera?.rotateLeft()
                } label: {
                    Label("Rotate Player View Left", systemImage: "rotate.left")
                }
                .disabled(playerCamera == nil)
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
                    playerCamera?.rotateRight()
                } label: {
                    Label("Rotate Player View Right", systemImage: "rotate.right")
                }
                .disabled(playerCamera == nil)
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
                Toggle(isOn: Binding($playerCamera)?.isActualSize ?? .constant(false)) {
                    Label("Actual Size Player View", systemImage: "1.magnifyingglass")
                }
                .disabled(
                    playerCamera?.actualSizeScale.min ?? 0 == 0
                        || playerCamera?.isActualSize ?? true,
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
                Toggle(isOn: Binding($playerCamera)?.isFitted ?? .constant(false)) {
                    Label("Zoom Player View to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                }
                .disabled(
                    playerCamera?.fittedScale.min ?? 0 == 0
                        || playerCamera?.isFitted ?? true,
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
                    playerCamera?.zoomIn()
                } label: {
                    Label("Zoom Player View In", systemImage: "plus.magnifyingglass")
                }
                .disabled(playerCamera == nil)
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
                    playerCamera?.zoomOut()
                } label: {
                    Label("Zoom Player View Out", systemImage: "minus.magnifyingglass")
                }
                .disabled(playerCamera == nil)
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
                Toggle(isOn: Binding($playerCamera)?.isSelected ?? .constant(false)) {
                    Label("Zoom Player View to Selection", systemImage: "text.magnifyingglass")
                }
                .disabled(
                    playerCamera?.selectedScale.min ?? 0 == 0
                        || playerCamera?.isSelected ?? true
                        || dungeon?.selection.isEmpty ?? true,
                )
            }

            Divider()
        }
    }
}
