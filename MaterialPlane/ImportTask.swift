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
                do {
                    currentContent = try context.fetch(ContentIndex.fetchDescriptorForCurrent()).first
                    do {
                        latestContent = try await ContentIndex.latestFromGitHub(in: context)
                    } catch _ as URLError {
                        // If we can't check the latest release, maybe we were already importing something else.
                        // Since shouldImport == true, this will bypass the confirmation dialog, and fire onChange.
                        latestContent = try context.fetch(ContentIndex.fetchDescriptorForImporting()).first
                    }
                } catch (let error) {
                    print(error)
                }

                // Ask about a new latest version.
                // onChange will automatically fire for a latestContent with shouldImport set to true or false.
                if let latestContent, (latestContent.shouldImport == nil &&
                                       (currentContent == nil || latestContent.name != currentContent!.name)) {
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
                guard latestContent.shouldImport ?? false else {
                    // Maybe we had a version we were already importing.
                    // This will cause onChange to re-fire since shouldImport would be going to true.
                    self.latestContent = try? context.fetch(ContentIndex.fetchDescriptorForImporting()).first
                    return
                }

                // TODO: Import here
                print("Should import \(latestContent.name)")
            }
    }
}
