//
//  AddCatalogSheet.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Sheet that adds a catalog to the Library, from the address or the folder it is read from.
///
/// The catalog is read as soon as its location is given, so that it is only added once it is known to be readable.
struct AddCatalogSheet: View {
    /// Action that dismisses the sheet.
    @Environment(\.dismiss) private var dismiss

    /// Model context of the store that the catalog is added to.
    @Environment(\.modelContext) private var modelContext

    /// Width and height of the 5etools icon beside the details of the catalog that was found.
    private static let iconSize: CGFloat = 56

    /// Pause in typing after which the catalog at the address is read.
    private static let typingPause = Duration.milliseconds(500)

    /// Address typed by the user, or the path of the folder they chose.
    @State private var address = ""

    /// Folder the user chose, which carries the access they gave to it.
    @State private var folderURL: URL?

    /// Whether the chooser of a folder is shown.
    @State private var isChoosing = false

    /// Catalog read from the address or the error reading it, `nil` until either is known.
    @State private var result: Result<Catalog, any Error>?

    /// Selection in the sidebar of the Library, which becomes the catalog that is added.
    @Binding private var selection: LibraryView.Selection?

    /// Initialize a sheet that adds a catalog.
    /// - Parameter selection: Selection in the sidebar of the Library, which becomes the catalog that is added.
    init(selection: Binding<LibraryView.Selection?>) {
        _selection = selection
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Catalog")
                .font(.title2)
                .bold()

            HStack {
                TextField("Location", text: $address)
                    .textFieldStyle(.roundedBorder)

                Button("Add Local…") {
                    isChoosing = true
                }
            }

            Text("The address of a 5etools site or GitHub repository.")
                .font(.callout)
                .foregroundStyle(.secondary)

            switch result {
            case let .success(catalog):
                GroupBox {
                    HStack(spacing: 12) {
                        Image(decorative: "5eIcon")
                            .resizable()
                            .frame(width: Self.iconSize, height: Self.iconSize)

                        VStack(alignment: .leading, spacing: 4) {
                            Label("Found \(catalog.origin.name)", systemImage: "checkmark.circle.fill")
                                .font(.headline)

                            if let version = catalog.version {
                                Text("Version \(version)")
                            }

                            Text("^[\(catalog.sources.count) source](inflect: true)")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(4)
                }
            case let .failure(error):
                GroupBox {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("This catalog can't be read", systemImage: "exclamationmark.triangle.fill")
                            .font(.headline)
                            .foregroundStyle(.red)

                        Text(verbatim: error.localizedDescription)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(4)
                }
            case nil:
                if !address.isEmpty {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            HStack {
                Spacer()

                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Add Catalog") {
                    add()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(catalog == nil)
            }
        }
        .padding(20)
        .frame(width: 640)
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.folder]) { choice in
            if case let .success(url) = choice {
                folderURL = url
                address = url.path(percentEncoded: false)
            }
        }
        .task(id: address) {
            await read()
        }
    }

    /// Catalog read from the address, or `nil` when there is none to add.
    private var catalog: Catalog? {
        if case let .success(catalog) = result { catalog } else { nil }
    }

    /// Adds the catalog to the store and selects it, and dismisses the sheet.
    private func add() {
        guard let catalog else { return }

        Task {
            do {
                let librarian = await Librarian.detached(modelContainer: modelContext.container)
                selection = try await .catalog(librarian.index(of: catalog.origin))
                dismiss()
            } catch {
                result = .failure(error)
            }
        }
    }

    /// Reads the catalog at the address, once the user has paused in typing it.
    private func read() async {
        result = nil
        guard !address.isEmpty else { return }

        do {
            try await Task.sleep(for: Self.typingPause)

            // The folder that was chosen is read by its own URL, since one made from its path has no access to it.
            let origin: Origin = if let folderURL, folderURL.path(percentEncoded: false) == address {
                .folder(folderURL)
            } else {
                try await Origin(address: address)
            }
            let catalog = try await origin.accessing {
                let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
                return try await ContentLoader(origin: origin).catalog(progress: progress)
            }
            result = .success(catalog)
        } catch {
            // A task that is cancelled is reading an address that has since changed.
            if !Task.isCancelled {
                result = .failure(error)
            }
        }
    }
}

#Preview {
    AddCatalogSheet(selection: .constant(nil))
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
}
