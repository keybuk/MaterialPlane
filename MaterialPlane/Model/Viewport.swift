//
//  Viewport.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/17/25.
//

import SwiftUI

@Observable
class Viewport {
    var position: CGPoint = .zero
    var size: CGSize = .zero

    var scale: CGFloat = 1.0
    let scaleFactor: CGFloat = 0.75

    var rotation: CGFloat = .zero

    var contentFrame: CGRect = .zero

    var zoomToMap: Bool = true

    func zoomIn() {
        scale *= scaleFactor
    }

    func zoomOut() {
        scale /= scaleFactor
    }

    var isActualSize: Bool {
        abs(scale - 1.0) < 0.01
    }

    func zoomToActualSize() {
        scale = 1.0
    }

    var isFitted: Bool {
        guard !contentFrame.isEmpty && size.width > 0 && size.height > 0 else { return false }

        let fittedPosition = CGPoint(x: contentFrame.origin.x + contentFrame.size.width / 2,
                           y: contentFrame.origin.y + contentFrame.size.height / 2)
        let fittedScale = max(contentFrame.size.width / size.width,
                    contentFrame.size.height / size.height)

        return (abs(position.x - fittedPosition.x) < 0.01 &&
                abs(position.y - fittedPosition.y) < 0.01 &&
                abs(scale - fittedScale) < 0.01)
    }

    func zoomToFit() {
        guard !contentFrame.isEmpty && size.width > 0 && size.height > 0 else { return }

        position = CGPoint(x: contentFrame.origin.x + contentFrame.width / 2,
                           y: contentFrame.origin.y + contentFrame.height / 2)
        scale = max(contentFrame.width / size.width,
                    contentFrame.height / size.height)
    }
}
