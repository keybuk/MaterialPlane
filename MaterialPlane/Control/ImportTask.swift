//
//  ImportTask.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import SwiftData
import SwiftUI

extension View {
    func importTask() -> some View {
        modifier(ImportTask())
    }
}

struct ImportTask: ViewModifier {
    @Environment(\.modelContext) private var context

    @State private var latestContent: ContentIndex? = nil
    @State private var currentContent: ContentIndex? = nil

    @State private var updateAvailable: Bool = false

    func body(content: Content) -> some View {
        content
            .task {
                guard ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return }

                do {
                    currentContent = try context.fetch(ContentIndex.fetchDescriptorForCurrent()).first
                    do {
                        latestContent = try await ContentIndex.latestFromGitHub(in: context)
                    } catch _ as URLError {
                        // If we can't check the latest release, get the most recent unimported one.
                        latestContent = try context.fetch(ContentIndex.fetchDescriptorForUnimported()).first
                    }
                } catch {
                    // TODO: Error reporting
                    print("Failed: \(error)")
                }

                // Ask about a new latest version.
                // onChange will automatically fire for a latestContent with shouldImport set to true or false.
                if let latestContent, latestContent.shouldImport == nil,
                   currentContent == nil || latestContent.name != currentContent!.name
                {
                    updateAvailable = true
                }
            }
            .confirmationDialog("Download 5eTools?", isPresented: $updateAvailable) {
                Button("Yes", role: .confirm) {
                    latestContent?.shouldImport = true
                }

                Button("No", role: .destructive) {
                    latestContent?.shouldImport = false
                }

                Button("Ask Again Later", role: .cancel) {
                    latestContent?.shouldImport = nil
                }
            } message: {
                VStack(alignment: .leading) {
                    if let latestContent {
                        Text("5eTools \(latestContent.name) is available.")
                    }
                    if let currentContent {
                        Text("You have \(currentContent.name).")
                    }
                }
            }
            .dialogIcon(Image("5eIcon"))
            .onChange(of: latestContent?.shouldImport, initial: false) {
                guard let latestContent, !latestContent.isImported else { return }

                if latestContent.shouldImport == true {
                    print("Import \(latestContent.name)")
                    Task {
                        do {
                            try await latestContent.importContent()

                            // TODO: Progress reporting
                            print("Cleaning up old content")
                            for contentIndex in try context.fetch(ContentIndex.fetchDescriptorForAll()) {
                                guard contentIndex != latestContent else { continue }

                                try contentIndex.removeFromCache()
                                context.delete(contentIndex)
                            }
                        } catch {
                            // TODO: Error reporting
                            print("Failed: \(error)")
                        }
                    }
                } else if latestContent.shouldImport == false {
                    print("Will not import \(latestContent.name)")
                    Task {
                        do {
                            // TODO: Progress reporting
                            print("Cleaning up old content")
                            for contentIndex in try context.fetch(ContentIndex.fetchDescriptorForUnimported()) {
                                guard contentIndex != latestContent else { continue }

                                try contentIndex.removeFromCache()
                                context.delete(contentIndex)
                            }
                        } catch {
                            // TODO: Error reporting
                            print("Failed: \(error)")
                        }
                    }
                }
            }
    }
}
