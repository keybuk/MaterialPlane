//
//  ImportBar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/26.
//

import FifthEdition
import Foundation
import SwiftData
import SwiftUI

/// Batches of sources being imported, and those that failed, as a bar along the bottom of a window.
///
/// The bar takes no space while there are no batches.
struct ImportBar: View {
    /// Batches that are importing sources.
    @Environment(ImportProgress.self) private var importProgress

    var body: some View {
        if !importProgress.batches.isEmpty {
            VStack(spacing: 0) {
                Divider()

                ForEach(importProgress.batches) { batch in
                    ImportBatchRow(
                        batch: batch,
                        stop: { importProgress.cancel(batch) },
                        dismiss: { importProgress.dismiss(batch) },
                    )
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
            }
            .background(.bar)
        }
    }
}

#Preview {
    // A site that isn't running fails the batch, so the bar shows the error.
    @Previewable @State var importProgress = ImportProgress()

    if let url = URL(string: "http://127.0.0.1:9"),
       let modelContainer = try? ModelContainer(
           for: OriginIndex.self,
           SourceIndex.self,
           EntityIndex.self,
           MapIndex.self,
           configurations: ModelConfiguration(isStoredInMemoryOnly: true),
       )
    {
        let source = Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core))

        Color.clear
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ImportBar()
            }
            .environment(importProgress)
            .frame(width: 720, height: 240)
            .task {
                let librarian = await Librarian.detached(modelContainer: modelContainer)
                let catalog = Catalog(origin: .site(url), sources: [source])
                importProgress.run(Manifest(sources: ["XMF"]), with: Importer(catalog: catalog, librarian: librarian))
            }
    }
}
