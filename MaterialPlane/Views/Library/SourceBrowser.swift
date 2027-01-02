//
//  SourceBrowser.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import SwiftUI

/// Content of a source of the Library, one kind at a time.
///
/// The kind is chosen in the toolbar, and each is shown by its own browser.
struct SourceBrowser: View {
    /// Source whose content is shown.
    private let source: Source

    /// Kind of content shown.
    @State private var entity: Entity = .creature

    /// Initialize a source browser.
    /// - Parameter source: Source whose content is shown.
    init(source: Source) {
        self.source = source
    }

    var body: some View {
        Group {
            if entity == .spell {
                SpellBrowser(source: source)
            } else {
                CreatureBrowser(source: source)
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Content", selection: $entity) {
                    Text("Creatures")
                        .tag(Entity.creature)
                    Text("Spells")
                        .tag(Entity.spell)
                }
                .pickerStyle(.segmented)
            }
        }
    }
}

#Preview(traits: .library) {
    SourceBrowser(source: Source(name: "Tenant's Handbook (2024)", identifier: "XTH", kind: .book(.core)))
}
