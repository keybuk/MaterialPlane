//
//  ActivityRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/5/26.
//

import SwiftUI

/// Row showing one activity and its progress.
struct ActivityRow: View {
    /// Activity to display.
    private let activity: Activity

    /// Initialize an activity view.
    ///
    /// - Parameter activity: Activity to display.
    init(activity: Activity) {
        self.activity = activity
    }

    var body: some View {
        HStack {
            Image(systemName: activity.systemImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 32, height: 32)
                .padding()

            VStack(alignment: .leading) {
                // This `if` seems like it does nothing, but without it, a ProgressView won't switch from indeterminate
                // to determinate.
                if activity.progress != nil {
                    ActivityProgress(activity: activity)
                } else {
                    ActivityProgress(activity: activity)
                }
            }
            .padding(.trailing)
        }
    }
}

/// Progress view for an activity, determinate once its progress is known.
private struct ActivityProgress: View {
    /// Activity whose progress is shown.
    let activity: Activity

    var body: some View {
        ProgressView(value: activity.progress, total: activity.total) {
            Text(activity.title)
                .font(.headline)
        } currentValueLabel: {
            if let caption = activity.caption {
                Text(caption)
            }
        }
    }
}

#Preview {
    @Previewable @State var activities = [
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
    ]

    ForEach(activities) { activity in
        ActivityRow(activity: activity)
    }
}
