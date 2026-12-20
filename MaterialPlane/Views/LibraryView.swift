//
//  LibraryView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import SwiftUI

struct LibraryView: View {
    var body: some View {
        NavigationStack {
            LibraryGrid(items: LibraryItem.placeholders)
                .navigationDestination(for: LibraryItem.self) { item in
                    LibraryItemView(item: item)
                }
        }
    }
}

#Preview(traits: .contentIndex) {
    LibraryView()
}
