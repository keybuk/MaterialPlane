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
/// Open button is there when the one source selected can be opened. The view that holds the bar shows it only while
/// sources are selected.
struct SelectionBar: View {
    /// Number of sources that are selected.
    private let count: Int

    /// Number of the selected sources that can be added.
    private let addCount: Int

    /// Number of the selected sources that can be updated.
    private let updateCount: Int

    /// Number of the selected sources that can be removed.
    private let removeCount: Int

    /// Whether the one source selected can be opened.
    private let canOpen: Bool

    /// Adds the selected sources that can be added.
    private let add: () -> Void

    /// Updates the selected sources that can be updated.
    private let update: () -> Void

    /// Removes the selected sources that can be removed.
    private let remove: () -> Void

    /// Opens the one source selected.
    private let open: () -> Void

    /// Initialize a selection bar.
    /// - Parameters:
    ///   - count: Number of sources that are selected.
    ///   - addCount: Number of the selected sources that can be added.
    ///   - updateCount: Number of the selected sources that can be updated.
    ///   - removeCount: Number of the selected sources that can be removed.
    ///   - canOpen: Whether the one source selected can be opened.
    ///   - add: Adds the selected sources that can be added.
    ///   - update: Updates the selected sources that can be updated.
    ///   - remove: Removes the selected sources that can be removed.
    ///   - open: Opens the one source selected.
    init(
        count: Int,
        addCount: Int,
        updateCount: Int,
        removeCount: Int,
        canOpen: Bool,
        add: @escaping () -> Void,
        update: @escaping () -> Void,
        remove: @escaping () -> Void,
        open: @escaping () -> Void,
    ) {
        self.count = count
        self.addCount = addCount
        self.updateCount = updateCount
        self.removeCount = removeCount
        self.canOpen = canOpen
        self.add = add
        self.update = update
        self.remove = remove
        self.open = open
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

                if canOpen {
                    Button("Open", action: open)
                }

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
            SelectionBar(
                count: 2,
                addCount: 2,
                updateCount: 0,
                removeCount: 0,
                canOpen: false,
                add: {},
                update: {},
                remove: {},
                open: {},
            )
        }
        .frame(width: 720, height: 240)
}

#Preview("Every Action") {
    Color.clear
        .safeAreaInset(edge: .top, spacing: 0) {
            SelectionBar(
                count: 5,
                addCount: 2,
                updateCount: 1,
                removeCount: 3,
                canOpen: false,
                add: {},
                update: {},
                remove: {},
                open: {},
            )
        }
        .frame(width: 720, height: 240)
}

#Preview("Open") {
    Color.clear
        .safeAreaInset(edge: .top, spacing: 0) {
            SelectionBar(
                count: 1,
                addCount: 0,
                updateCount: 1,
                removeCount: 1,
                canOpen: true,
                add: {},
                update: {},
                remove: {},
                open: {},
            )
        }
        .frame(width: 720, height: 240)
}
