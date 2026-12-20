//
//  Activity.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/5/26.
//

import Foundation

/// A background activity being performed.
struct Activity: Identifiable {
    var id: UUID = .init()

    /// Display title for the task.
    let title: String

    /// System image to associate with the task.
    let systemImage: String

    /// Progress towards ``total`` or `nil`.
    var progress: Double?

    /// Total that ``progress`` will reach when task complete.
    var total: Double = 1.0

    /// Caption for this point in the task progress.
    var caption: String?
}
