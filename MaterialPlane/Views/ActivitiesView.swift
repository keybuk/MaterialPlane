//
//  ActivitiesView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/5/26.
//

import IdentifiedCollections
import SwiftUI

/// View listing the activities in progress.
struct ActivitiesView: View {
    /// Activities to display.
    private let activities: Activities

    /// Initialize an activities view.
    ///
    /// - Parameter activities: Activities to display.
    init(activities: Activities) {
        self.activities = activities
    }

    var body: some View {
        ScrollView(.vertical) {
            VStack {
                if let activity = activities.current.first {
                    ActivityRow(activity: activity)
                }

                ForEach(activities.current.dropFirst()) { activity in
                    Divider()
                        .padding(.leading, 72)
                        .padding(.trailing)

                    ActivityRow(activity: activity)
                }
            }
            .frame(width: 400)
            .fixedSize()
        }
        .defaultScrollAnchor(.bottom)
        .frame(minHeight: 72, maxHeight: 400)
        .fixedSize()
    }
}

#Preview {
    @Previewable @State var activities: Activities = [
        Activity(
            title: "Checking for New Achievements",
            systemImage: "trophy",
        ),
        Activity(
            title: "Opening Loot Boxes",
            systemImage: "gift",
            progress: 2,
            total: 5,
            caption: "Platinum Asshole Box",
        ),
    ]

    ActivitiesView(activities: activities)
}

#Preview {
    @Previewable @State var activities: Activities = []

    ActivitiesView(activities: activities)
}

#Preview {
    @Previewable @State var activities: Activities = [
        Activity(
            title: "Checking for New Achievements",
            systemImage: "trophy",
        ),
        Activity(
            title: "Opening Loot Boxes",
            systemImage: "gift",
            progress: 2,
            total: 5,
            caption: "Platinum Asshole Box",
        ),
        Activity(
            title: "Fighting Monsters",
            systemImage: "figure.archery.circle",
            caption: "Rolling for Initiative",
        ),
        Activity(
            title: "Downloading 5etools-v2.26.0.zip",
            systemImage: "square.and.arrow.down",
            progress: 3.5,
            total: 10,
            caption: "3.5 GB of 10.0 GB",
        ),
        Activity(
            title: "Verifying img-v2.26.0.z02",
            systemImage: "photo.badge.magnifyingglass",
        ),
        Activity(
            title: "Downloading img-v2.26.0.z03",
            systemImage: "square.and.arrow.down.on.square",
            progress: 5,
            total: 10,
            caption: "5.0 GB of 10 GB",
        ),
    ]

    ActivitiesView(activities: activities)
}
