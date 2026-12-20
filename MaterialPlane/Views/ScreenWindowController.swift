//
//  ScreenWindowController.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import AppKit
import SwiftUI

/// Window controller for a borderless window filling a display.
final class ScreenWindowController: NSWindowController {
    /// Display the window fills.
    let screen: NSScreen

    /// Create a window controller.
    /// - Parameters:
    ///   - screen: Display the window fills.
    ///   - content: Content of the window.
    init(on screen: NSScreen, @ViewBuilder content: () -> some View) {
        let window = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen,
        )

        window.isOpaque = true
        window.backgroundColor = .black
        window.hasShadow = false

        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces]

        window.contentView = NSHostingView(rootView: content().ignoresSafeArea())
        window.setFrame(screen.frame, display: true)

        self.screen = screen
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }
}
