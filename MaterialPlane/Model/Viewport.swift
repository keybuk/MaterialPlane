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
}
