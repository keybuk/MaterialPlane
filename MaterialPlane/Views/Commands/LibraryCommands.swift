//
//  LibraryCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import AppKit
import SwiftData
import SwiftUI

/// Commands in the menu named for the app that act on the Library.
struct LibraryCommands: Commands {
    /// Action that opens a window.
    @Environment(\.openWindow) private var openWindow

    /// Name of the catalog that the Library window has selected, or selects when it is shown.
    @AppStorage(LibraryView.catalogNameKey) private var catalogName: String?

    /// Model container of the Library.
    private let modelContainer: ModelContainer

    /// Create the commands.
    /// - Parameter modelContainer: Model container of the Library.
    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button("Check Library for Updates", systemImage: "arrow.clockwise") {
                Task {
                    await checkForUpdates()
                }
            }
        }
    }

    /// Checks every catalog for a newer version, and says what it found.
    ///
    /// The Library window is shown when a source can be updated, at a catalog that has the update: the one it has
    /// selected, or else the first that has one. Otherwise an alert says that there are no updates, and each catalog
    /// that couldn't be checked has an alert of its own either way.
    @MainActor
    private func checkForUpdates() async {
        do {
            // Asked for by name, so a repository is checked however recently it was.
            let librarian = await Librarian.detached(modelContainer: modelContainer)
            let errors = try await librarian.checkOrigins(ignoringInterval: true)
            let names = try await librarian.catalogsWithUpdates()
            if let name = names.first {
                let isSelected = if let catalogName { names.contains(catalogName) } else { false }
                if !isSelected {
                    catalogName = name
                }
                openWindow(id: "library")
            }

            for (name, error) in errors.sorted(by: { $0.key < $1.key }) {
                let alert = NSAlert()
                alert.alertStyle = .warning
                alert.messageText = String(localized: "The catalog \(name) couldn't be checked for updates")
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }

            if errors.isEmpty, names.isEmpty {
                let alert = NSAlert()
                alert.messageText = String(localized: "Your Library is up to date")
                alert.runModal()
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
