//
//  ImportTask.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import SwiftData
import SwiftUI

/// Modifier that checks for a 5etools update, and asks to download and import it.
struct ImportTaskModifier: ViewModifier {
    /// Model context to import content into.
    @Environment(\.modelContext) private var modelContext

    /// Activities to report progress to.
    private let activities: Activities

    /// Whether the check for an update has been made.
    @Binding private var importChecked: Bool

    /// Importer of the update.
    /// Error from the check or the import, shown in an alert.
    @State private var importer: ReleaseImporter?
    @State private var importError: any Error?

    /// Name of the imported release.
    /// Name of the release available to import.
    /// Whether the user chose to import the update, or `nil` to ask again later.
    /// Whether an update is available, showing the confirmation dialog.
    @State private var currentName: String?
    @State private var latestName: String?
    @State private var shouldImport: Bool?
    @State private var updateAvailable = false

    /// Initialize an import task modifier.
    /// - Parameters:
    ///   - activities: Activities to report progress to.
    ///   - importChecked: Binding to whether the check for an update has been made.
    init(activities: Activities, importChecked: Binding<Bool>) {
        self.activities = activities
        _importChecked = importChecked
    }

    func body(content: Content) -> some View {
        let showError = Binding {
            importError != nil
        } set: { _ in
            importError = nil
        }

        content
            .task {
                guard !importChecked else { return }
                guard !ProcessInfo.processInfo.isRunningForPreviews else { return }

                let importer = ReleaseImporter(modelContainer: modelContext.container, activities: activities)
                self.importer = importer
                do {
                    (currentName, latestName) = try await importer.checkForUpdate()
                    updateAvailable = latestName != nil
                } catch {
                    importError = error
                }

                importChecked = true
            }
            .confirmationDialog("Download 5eTools?", isPresented: $updateAvailable) {
                Button("Yes", role: .confirm) {
                    shouldImport = true
                }
                Button("No", role: .destructive) {
                    shouldImport = false
                }
                Button("Ask Again Later", role: .cancel) {
                    shouldImport = nil
                }
            } message: {
                VStack(alignment: .leading) {
                    if let latestName {
                        Text("5eTools \(latestName) is available.")
                    }
                    if let currentName {
                        Text("You have \(currentName).")
                    }
                }
            }
            .alert("Import Error",
                   isPresented: showError,
                   presenting: importError,
                   actions: { _ in
                       Button("OK") {}
                   },
                   message: { error in
                       Text(verbatim: error.localizedDescription)
                   })
            .dialogIcon(Image("5eIcon"))
            .onChange(of: shouldImport, initial: false) {
                guard let importer, let shouldImport else { return }
                Task {
                    do {
                        if shouldImport {
                            try await importer.importContent()
                        } else {
                            try await importer.skipRelease()
                        }
                    } catch {
                        importError = error
                    }
                }
            }
    }
}

extension View {
    /// Check for a 5etools update, and ask to download and import it.
    /// - Parameters:
    ///   - activities: Activities to report progress to.
    ///   - importChecked: Binding to whether the check for an update has been made.
    /// - Returns: View that checks for an update.
    func importTask(activities: Activities, importChecked: Binding<Bool>) -> some View {
        modifier(ImportTaskModifier(activities: activities, importChecked: importChecked))
    }
}
