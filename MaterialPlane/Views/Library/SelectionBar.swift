//
//  SelectionBar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import SwiftUI

/// Sources of a catalog that are selected, as a bar along the top of its view, with a button for each action that
/// applies to any of them.
///
/// Each button gives the number of the selected sources that it acts on, and is left out when it acts on none. The
/// view that holds the bar shows it only while sources are selected.
struct SelectionBar: View {
    /// Number of sources that are selected.
    private let count: Int

    /// Number of the selected sources that can be added.
    private let addCount: Int

    /// Number of the selected sources that can be updated.
    private let updateCount: Int

    /// Number of the selected sources that can be removed.
    private let removeCount: Int

    /// Adds the selected sources that can be added.
    private let add: () -> Void

    /// Updates the selected sources that can be updated.
    private let update: () -> Void

    /// Removes the selected sources that can be removed.
    private let remove: () -> Void

    /// Initialize a selection bar.
    /// - Parameters:
    ///   - count: Number of sources that are selected.
    ///   - addCount: Number of the selected sources that can be added.
    ///   - updateCount: Number of the selected sources that can be updated.
    ///   - removeCount: Number of the selected sources that can be removed.
    ///   - add: Adds the selected sources that can be added.
    ///   - update: Updates the selected sources that can be updated.
    ///   - remove: Removes the selected sources that can be removed.
    init(
        count: Int,
        addCount: Int,
        updateCount: Int,
        removeCount: Int,
        add: @escaping () -> Void,
        update: @escaping () -> Void,
        remove: @escaping () -> Void,
    ) {
        self.count = count
        self.addCount = addCount
        self.updateCount = updateCount
        self.removeCount = removeCount
        self.add = add
        self.update = update
        self.remove = remove
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label {
                    Text("^[\(count) source](inflect: true) selected")
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.tint)
                }

                Spacer()

                if addCount > 0 {
                    Button("Add \(addCount)", action: add)
                }

                if updateCount > 0 {
                    Button("Update \(updateCount)", action: update)
                }

                if removeCount > 0 {
                    Button("Remove \(removeCount)", role: .destructive, action: remove)
                }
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
            SelectionBar(count: 2, addCount: 2, updateCount: 0, removeCount: 0, add: {}, update: {}, remove: {})
        }
        .frame(width: 720, height: 240)
}

#Preview("Every Action") {
    Color.clear
        .safeAreaInset(edge: .top, spacing: 0) {
            SelectionBar(count: 5, addCount: 2, updateCount: 1, removeCount: 3, add: {}, update: {}, remove: {})
        }
        .frame(width: 720, height: 240)
}
