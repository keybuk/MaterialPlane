//
//  CameraCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

/// Commands in the View menu that move, rotate and zoom the cameras.
struct CameraCommands: Commands {
    /// Camera of the focused Dungeon Master view.
    /// Camera of the focused Player View.
    /// Dungeon of the focused scene.
    @FocusedBinding(\.dungeonMasterCamera) private var dungeonMasterCamera
    @FocusedBinding(\.playerCamera) private var playerCamera
    @FocusedValue(Dungeon.self) private var dungeon

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Divider()

            cameraButton(
                "Rotate Left",
                player: "Rotate Player View Left",
                systemImage: "rotate.left",
                shortcut: KeyboardShortcut("["),
            ) {
                dungeonMasterCamera?.rotateLeft()
            } playerAction: {
                playerCamera?.rotateLeft()
            }

            cameraButton(
                "Rotate Right",
                player: "Rotate Player View Right",
                systemImage: "rotate.right",
                shortcut: KeyboardShortcut("]"),
            ) {
                dungeonMasterCamera?.rotateRight()
            } playerAction: {
                playerCamera?.rotateRight()
            }

            Divider()

            cameraToggle(
                "Actual Size",
                player: "Actual Size Player View",
                systemImage: "1.magnifyingglass",
                shortcut: KeyboardShortcut("0"),
                isOn: \.isActualSize,
                scale: \.actualSizeScale,
                requiresSelection: false,
            )

            cameraToggle(
                "Zoom to Fit",
                player: "Zoom Player View to Fit",
                systemImage: "arrow.up.left.and.down.right.magnifyingglass",
                shortcut: KeyboardShortcut("9"),
                isOn: \.isFitted,
                scale: \.fittedScale,
                requiresSelection: false,
            )

            cameraButton(
                "Zoom In",
                player: "Zoom Player View In",
                systemImage: "plus.magnifyingglass",
                shortcut: KeyboardShortcut("+"),
                playerShortcut: KeyboardShortcut("=", modifiers: [.control, .command]),
            ) {
                dungeonMasterCamera?.zoomIn()
            } playerAction: {
                playerCamera?.zoomIn()
            }

            cameraButton(
                "Zoom Out",
                player: "Zoom Player View Out",
                systemImage: "minus.magnifyingglass",
                shortcut: KeyboardShortcut("-"),
            ) {
                dungeonMasterCamera?.zoomOut()
            } playerAction: {
                playerCamera?.zoomOut()
            }

            cameraToggle(
                "Zoom to Selection",
                player: "Zoom Player View to Selection",
                systemImage: "text.magnifyingglass",
                shortcut: KeyboardShortcut("8", modifiers: [.shift, .command]),
                isOn: \.isSelected,
                scale: \.selectedScale,
                requiresSelection: true,
            )

            Divider()
        }
    }

    /// Button acting on the Dungeon Master camera, with an alternate acting on the Player View camera while Control is
    /// held.
    /// - Parameters:
    ///   - title: Title of the button.
    ///   - playerTitle: Title of the alternate button.
    ///   - systemImage: Name of the system image for both buttons.
    ///   - shortcut: Keyboard shortcut of the button.
    ///   - playerShortcut: Keyboard shortcut of the alternate button, if it needs its own.
    ///   - action: Action on the Dungeon Master camera.
    ///   - playerAction: Action on the Player View camera.
    /// - Returns: Button with its alternate.
    private func cameraButton(
        _ title: LocalizedStringKey,
        player playerTitle: LocalizedStringKey,
        systemImage: String,
        shortcut: KeyboardShortcut,
        playerShortcut: KeyboardShortcut? = nil,
        action: @escaping () -> Void,
        playerAction: @escaping () -> Void,
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
        }
        .disabled(dungeonMasterCamera == nil)
        .keyboardShortcut(shortcut)
        .modifierKeyAlternate(.control) {
            Button(action: playerAction) {
                Label(playerTitle, systemImage: systemImage)
            }
            .disabled(playerCamera == nil)
            .keyboardShortcut(playerShortcut)
        }
    }

    /// Toggle for a zoom of the Dungeon Master camera, with an alternate for the Player View camera while Control is
    /// held.
    /// - Parameters:
    ///   - title: Title of the toggle.
    ///   - playerTitle: Title of the alternate toggle.
    ///   - systemImage: Name of the system image for both toggles.
    ///   - shortcut: Keyboard shortcut of the toggle.
    ///   - isOn: Camera property that is true while the camera is at this zoom.
    ///   - scale: Camera property holding the scale of this zoom, zero when there is nothing to zoom to.
    ///   - requiresSelection: Whether the zoom needs a selection.
    /// - Returns: Toggle with its alternate.
    private func cameraToggle(
        _ title: LocalizedStringKey,
        player playerTitle: LocalizedStringKey,
        systemImage: String,
        shortcut: KeyboardShortcut,
        isOn: WritableKeyPath<Camera, Bool>,
        scale: KeyPath<Camera, CGSize>,
        requiresSelection: Bool,
    ) -> some View {
        let isSelectionMissing = requiresSelection && dungeon?.selection.isEmpty ?? true

        return Toggle(isOn: Binding($dungeonMasterCamera)?[dynamicMember: isOn] ?? .constant(false)) {
            Label(title, systemImage: systemImage)
        }
        .disabled(
            dungeonMasterCamera?[keyPath: scale].min ?? 0 == 0
                || dungeonMasterCamera?[keyPath: isOn] ?? true
                || isSelectionMissing,
        )
        .keyboardShortcut(shortcut)
        .modifierKeyAlternate(.control) {
            Toggle(isOn: Binding($playerCamera)?[dynamicMember: isOn] ?? .constant(false)) {
                Label(playerTitle, systemImage: systemImage)
            }
            .disabled(
                playerCamera?[keyPath: scale].min ?? 0 == 0
                    || playerCamera?[keyPath: isOn] ?? true
                    || isSelectionMissing,
            )
        }
    }
}
