//
//  ViewCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SwiftUI

struct ViewCommands: Commands {
    @FocusedValue(\.viewport) private var focusedViewport: Viewport?

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            
            Button {
                focusedViewport?.rotation -= .pi / 4
            } label: {
                HStack {
                    Label("Rotate Left", systemImage: "rotate.left")
                }
            }
            .keyboardShortcut("L")
            
            Button {
                focusedViewport?.rotation += .pi / 4
            } label: {
                HStack {
                    Label("Rotate Right", systemImage: "rotate.right")
                }
            }
            .keyboardShortcut("R")
            
            Divider()
            
            Button {
                focusedViewport?.zoomToActualSize()
            } label: {
                HStack {
                    if focusedViewport?.isActualSize ?? false {
                        Image(systemName: "checkmark")
                    }
                    Label("Actual Size", systemImage: "1.magnifyingglass")
                }
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(focusedViewport?.isActualSize ?? true)
            
            Button {
                focusedViewport?.zoomToFit()
            } label: {
                HStack {
                    if focusedViewport?.isFitted ?? false {
                        Image(systemName: "checkmark")
                    }
                    Label("Zoom to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                }
            }
            .keyboardShortcut("9", modifiers: .command)
            .disabled(focusedViewport?.isFitted ?? true)
            
            Button {
                focusedViewport?.zoomIn()
            } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .keyboardShortcut("+", modifiers: .command)
            .disabled(focusedViewport == nil)
            
            Button {
                focusedViewport?.zoomOut()
            } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(focusedViewport == nil)

            Divider()
        }
    }
}
