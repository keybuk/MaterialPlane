//
//  Activity.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/5/26.
//

import Foundation
import IdentifiedCollections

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
        if let idx = current.index(id: activity.id) {
            current[idx] = activity
        } else {
            preconditionFailure("Activity updated after removal")
        }
    }

    func remove(_ activity: Activity) {
        current.remove(activity)
    }

    nonisolated func deferredRemove(_ activity: Activity) {
        Task { @MainActor in
            current.remove(activity)
        }
    }
}

extension Activities: ExpressibleByArrayLiteral {
    convenience init(arrayLiteral elements: Activity...) {
        self.init()
        current.append(contentsOf: elements)
    }
}
