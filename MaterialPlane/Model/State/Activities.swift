//
//  Activities.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import IdentifiedCollections

/// Long-running activities shown to the user, such as imports.
@MainActor
@Observable
final class Activities {
    /// Activities in progress, in the order they began.
    var current: IdentifiedArrayOf<Activity> = []

    /// Begin a new activity.
    /// - Parameters:
    ///   - title: Display title for the activity.
    ///   - systemImage: System image to associate with the activity.
    ///   - total: Expected total for progress reporting, or `nil` for an activity of indeterminate time.
    /// - Returns: ``Activity`` added to the array.
    func append(title: String, systemImage: String, total: Double? = nil) -> Activity {
        let activity = Activity(title: title,
                                systemImage: systemImage,
                                progress: total != nil ? 0 : nil,
                                total: total ?? 1)
        current.append(activity)
        return activity
    }

    /// Update an activity in progress.
    /// - Parameter activity: Updated activity, with the same identifier as the one it replaces.
    func update(_ activity: Activity) {
        if let index = current.index(id: activity.id) {
            current[index] = activity
        } else {
            preconditionFailure("Activity updated after removal")
        }
    }

    /// Remove a finished activity.
    /// - Parameter activity: Activity to remove.
    func remove(_ activity: Activity) {
        current.remove(activity)
    }
}

extension Activities: ExpressibleByArrayLiteral {
    convenience init(arrayLiteral elements: Activity...) {
        self.init()
        current.append(contentsOf: elements)
    }
}
