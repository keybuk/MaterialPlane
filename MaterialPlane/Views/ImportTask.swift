//
//  ImportTask.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import SwiftData
import SwiftUI

extension View {
    func importTask(activities: Activities) -> some View {
        modifier(ImportTask(activities: activities))
    }
}

struct ImportTask: ViewModifier {
    @Environment(\.modelContext) private var modelContext

    var activities: Activities

    @State private var importer: Importer?
    @State private var importChecked = false
    @State private var importError: (any Error)?

    @State private var currentName: String?
    @State private var latestName: String?
    @State private var shouldImport: Bool?

    func body(content: Content) -> some View {
        let showError = Binding {
            importError != nil
        } set: { _ in
            importError = nil
        }

        content
            .task {
                guard !importChecked else { return }
                guard ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return }

                importer = Importer(modelContainer: modelContext.container, activities: activities)
                do {
                    (currentName, latestName) = try await importer!.checkForUpdate()
                } catch {
                    importError = error
                }

                importChecked = true
            }
            .confirmationDialog("Download 5eTools?",
                                isPresented: Binding(get: { latestName != nil }, set: { _ in }))
            {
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
                   }, message: { error in
                       Text("\(error.localizedDescription)")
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
