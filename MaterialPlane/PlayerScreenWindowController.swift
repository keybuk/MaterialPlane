//
//  PlayerScreenWindowController.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/15/25.
//

import AppKit
import SwiftUI

class PlayerScreenWindowController: NSWindowController {
    private(set) var screen: NSScreen!
    
    convenience init(on screen: NSScreen) {
        let window = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )
                
        window.isOpaque = true
        window.backgroundColor = .black
        window.hasShadow = false
        
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces]

        // FIXME: Hard-coding the dungeon here
        window.contentView = NSHostingView(rootView: PlayerScreenView(dungeon: Dungeon.world).ignoresSafeArea())
        window.setFrame(screen.frame, display: true)

        self.init(window: window)
        self.screen = screen
    }
}

