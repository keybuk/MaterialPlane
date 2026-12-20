//
//  Activities.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import IdentifiedCollections

@MainActor
@Observable
final class Activities {
    var current: IdentifiedArrayOf<Activity> = []

    /// Begin a new activity.
    /// - Parameters:
    ///   - title: Display title for the activity.
    ///   - systemImage: System image to associate with the activity.
    ///   - total: Expected total for progress reporting, or `nil` for an activity of interderminate time.
    /// - Returns: `Activity` added to the array.
    func append(title: String, systemImage: String, total: Double? = nil) -> Activity {
        let activity = Activity(title: title,
                                systemImage: systemImage,
                                progress: total != nil ? 0 : nil,
                                total: total ?? 1)
        current.append(activity)
        return activity
    }

    func update(_ activity: Activity) {
        if let index = current.index(id: activity.id) {
            current[index] = activity
        } else {
            preconditionFailure("Activity updated after removal")
        }
    }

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
