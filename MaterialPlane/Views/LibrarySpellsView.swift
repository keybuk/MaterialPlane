//
//  LibrarySpellsView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import SwiftUI

struct LibrarySpellsView: View {
    var body: some View {
        // TODO: List spells, and show the selected spell, once spells are imported.
        HSplitView {
            List {}
                .frame(minWidth: 200, idealWidth: 250, maxWidth: 400)

            ContentUnavailableView("No Spell Selected", systemImage: "sparkles")
                .frame(minWidth: 400, maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

#Preview {
    LibrarySpellsView()
}
