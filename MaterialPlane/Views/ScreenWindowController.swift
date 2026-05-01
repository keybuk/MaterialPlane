//
//  ScreenWindowController.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import AppKit
import SwiftUI

final class ScreenWindowController: NSWindowController {
    private(set) var screen: NSScreen!

    convenience init(on screen: NSScreen, @ViewBuilder content: () -> some View) {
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

        self.init(window: window)
        self.screen = screen
    }

    func show(@ViewBuilder content: () -> some View) {
        window?.contentView = NSHostingView(rootView: content().ignoresSafeArea())
    }
}
