//
//  Screens.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import SwiftUI

@MainActor
@Observable
final class Screens {
    private(set) var available: [NSScreen] = []

    private var windowControllers: [ScreenWindowController] = []

    /// Observer for ``NSApplication.didChangeScreenParametersNotification``
    private var didChangeScreenParametersObserver: Any?

    static let shared = Screens()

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

    @MainActor
    deinit {
        if let didChangeScreenParametersObserver {
            NotificationCenter.default.removeObserver(didChangeScreenParametersObserver)
        }
    }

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

    func isOpen(_ screen: NSScreen) -> Bool {
        windowControllers.firstIndex(where: { $0.screen == screen }) != nil
    }

    func openScreen(_ screen: NSScreen, @ViewBuilder content: () -> some View) {
        let windowController = ScreenWindowController(on: screen, content: content)
        windowControllers.append(windowController)
        windowController.showWindow(self)
    }

    func showOnScreen(_ screen: NSScreen, @ViewBuilder content: () -> some View) {
        guard let windowController = windowControllers.first(where: { $0.screen == screen }) else { return }
        windowController.show(content: content)
    }

    func closeScreen(_ screen: NSScreen) {
        guard let index = windowControllers.firstIndex(where: { $0.screen == screen }) else { return }
        windowControllers
            .remove(at: index)
            .close()
    }
}
