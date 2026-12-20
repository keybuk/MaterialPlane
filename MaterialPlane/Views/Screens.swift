//
//  Screens.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

/// Displays other than the main one, and the full-screen Player Views shown on them.
@MainActor
@Observable
final class Screens {
    /// Shared instance for the app.
    static let shared = Screens()

    /// Displays other than the one with the keyboard focus.
    private(set) var available: [NSScreen] = []

    /// Window controllers of the open Player Views.
    private var windowControllers: [ScreenWindowController] = []

    /// Observer for ``NSApplication.didChangeScreenParametersNotification``.
    private var didChangeScreenParametersObserver: Any?

    /// Initialize the screens, observing changes to the displays.
    private init() {
        updateScreens()

        didChangeScreenParametersObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main,
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateScreens()
            }
        }
    }

    isolated deinit {
        if let didChangeScreenParametersObserver {
            NotificationCenter.default.removeObserver(didChangeScreenParametersObserver)
        }
    }

    /// Update the available displays, and close windows on displays that have gone.
    private func updateScreens() {
        // Filter the screen that has the keyboard focus from the standard list of screens.
        available = NSScreen.screens
            .filter { screen in
                screen != NSScreen.main
            }

        // Close any window controllers whose screen has gone, or that are on the wrong screen.
        let removeIndex = windowControllers.partition { windowController in
            windowController.window?.screen != windowController.screen ||
                available.contains(windowController.screen)
        }
        while removeIndex < windowControllers.count {
            windowControllers
                .remove(at: removeIndex)
                .close()
        }
    }

    /// Returns whether a Player View is open on a display.
    /// - Parameter screen: Display to check.
    /// - Returns: `true` if a Player View is open on the display.
    func isOpen(_ screen: NSScreen) -> Bool {
        windowControllers.contains(where: { $0.screen == screen })
    }

    /// Open a full-screen window on a display.
    /// - Parameters:
    ///   - screen: Display to open the window on.
    ///   - content: Content of the window.
    func openScreen(_ screen: NSScreen, @ViewBuilder content: () -> some View) {
        let windowController = ScreenWindowController(on: screen, content: content)
        windowControllers.append(windowController)
        windowController.showWindow(self)
    }

    /// Close the full-screen window on a display.
    /// - Parameter screen: Display whose window is closed.
    func closeScreen(_ screen: NSScreen) {
        guard let index = windowControllers.firstIndex(where: { $0.screen == screen }) else { return }
        windowControllers
            .remove(at: index)
            .close()
    }
}
