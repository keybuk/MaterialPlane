//
//  UpdateBar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/1/27.
//

import SwiftUI

/// Updates that a catalog has of imported sources, as a bar along the top of its view, with a button that makes all
/// of them.
///
/// The view that holds the bar shows it only while there are updates.
struct UpdateBar: View {
    /// Number of sources that can be updated.
    private let count: Int

    /// Updates all of the sources.
    private let update: () -> Void

    /// Initialize an update bar.
    /// - Parameters:
    ///   - count: Number of sources that can be updated.
    ///   - update: Updates all of the sources.
    init(count: Int, update: @escaping () -> Void) {
        self.count = count
        self.update = update
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label {
                    Text("^[\(count) source](inflect: true) can be updated")
                } icon: {
                    Image(systemName: "arrow.up.circle.fill")
                        .foregroundStyle(.green)
                }

                Spacer()

                Button("Update All", action: update)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            Divider()
        }
        .background(.bar)
    }
}

#Preview {
    Color.clear
        .safeAreaInset(edge: .top, spacing: 0) {
            UpdateBar(count: 3) {}
        }
        .frame(width: 720, height: 240)
}
