//
//  PlayerScreenController.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import Combine
import SwiftUI

// FIXME: This is about the most inefficient way to do this, but fortunately the screens list is very small.

class PlayerScreenController: ObservableObject {
    @Published private(set) var availableScreens: [NSScreen] = []
    
    @Published private var windowControllers: [PlayerScreenWindowController] = []
    var activeScreens: [NSScreen] {
        windowControllers.map { windowController in
            windowController.screen
        }
    }

    private var cancellable: Cancellable?

    static let shared = PlayerScreenController()
    
    private init() {
        updateScreens()
        
        cancellable = NotificationCenter.default
            .publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink() { _ in self.updateScreens() }
    }
    
    private func updateScreens() {
        // Filter the screen that has the keyboard focus from the standard list of screens.
        let screens = NSScreen.screens
            .filter { screen in
                screen != NSScreen.main
            }
        if screens == availableScreens {
            return
        }

        availableScreens = screens
        
        // Remove any window controllers whose screen has gone, or that are on the wrong screen.
        let removeIndex = windowControllers.partition { windowController in
            windowController.window?.screen != windowController.screen ||
            availableScreens.firstIndex(of: windowController.screen) == nil
        }
        while removeIndex < windowControllers.count {
            let windowController = windowControllers.remove(at: removeIndex)
            windowController.close()
        }
    }
    
    func activateScreen(on screen: NSScreen) {
        let windowController = PlayerScreenWindowController(on: screen) {
            PlayerScreenView()
        }
        windowControllers.append(windowController)
        windowController.showWindow(self)
    }
    
    func deactivateScreen(on screen: NSScreen) {
        guard let index = windowControllers.firstIndex(where: { windowController in
            windowController.screen == screen
        }) else { return }
        
        let windowController = windowControllers.remove(at: index)
        windowController.close()
    }
}
