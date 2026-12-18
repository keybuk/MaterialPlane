//
//  CameraCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct CameraCommands: Commands {
    @FocusedBinding(\.dungeonMasterCamera) private var dungeonMasterCamera
    @FocusedBinding(\.playerCamera) private var playerCamera
    @FocusedValue(Dungeon.self) private var dungeon

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Divider()

            Button {
                dungeonMasterCamera?.rotateLeft()
            } label: {
                Label("Rotate Left", systemImage: "rotate.left")
            }
            .disabled(dungeonMasterCamera == nil)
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
                dungeonMasterCamera?.rotateRight()
            } label: {
                Label("Rotate Right", systemImage: "rotate.right")
            }
            .disabled(dungeonMasterCamera == nil)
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

            Toggle(isOn: Binding($dungeonMasterCamera)?.isActualSize ?? .constant(false)) {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .disabled(
                dungeonMasterCamera?.actualSizeScale.min ?? 0 == 0
                    || dungeonMasterCamera?.isActualSize ?? true,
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

            Toggle(isOn: Binding($dungeonMasterCamera)?.isFitted ?? .constant(false)) {
                Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
            }
            .disabled(
                dungeonMasterCamera?.fittedScale.min ?? 0 == 0
                    || dungeonMasterCamera?.isFitted ?? true,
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
                dungeonMasterCamera?.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .disabled(dungeonMasterCamera == nil)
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
                dungeonMasterCamera?.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .disabled(dungeonMasterCamera == nil)
            .keyboardShortcut("-")
            .modifierKeyAlternate(.control) {
                Button {
                    playerCamera?.zoomOut()
                } label: {
                    Label("Zoom Player View Out", systemImage: "minus.magnifyingglass")
                }
                .disabled(playerCamera == nil)
            }

            Toggle(isOn: Binding($dungeonMasterCamera)?.isSelected ?? .constant(false)) {
                Label("Zoom to Selection", systemImage: "text.magnifyingglass")
            }
            .disabled(
                dungeonMasterCamera?.selectedScale.min ?? 0 == 0
                    || dungeonMasterCamera?.isSelected ?? true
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
