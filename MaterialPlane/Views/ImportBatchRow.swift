//
//  ImportBatchRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/26.
//

import Foundation
import SwiftUI

/// A batch of sources being imported, as a row.
///
/// A batch that is running shows its progress, with a button to stop it. One that failed says why, with a button to
/// dismiss it.
struct ImportBatchRow: View {
    /// Width and height of the button, which is large enough to tap on a touchscreen.
    private static let buttonSize = 28.0

    /// Batch to display.
    private let batch: ImportProgress.Batch

    /// Action that stops the batch while it is running.
    private let stop: () -> Void

    /// Action that dismisses the batch once it has failed.
    private let dismiss: () -> Void

    /// Initialize an import batch row.
    /// - Parameters:
    ///   - batch: Batch to display.
    ///   - stop: Action that stops the batch while it is running.
    ///   - dismiss: Action that dismisses the batch once it has failed.
    init(batch: ImportProgress.Batch, stop: @escaping () -> Void, dismiss: @escaping () -> Void) {
        self.batch = batch
        self.stop = stop
        self.dismiss = dismiss
    }

    var body: some View {
        HStack(spacing: 12) {
            if let error = batch.error {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title2)
                    .foregroundStyle(.yellow)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(batch.names.formatted(.list(type: .and))) couldn't be imported")
                        .lineLimit(1)

                    Text(verbatim: error.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .help(Text(verbatim: error.localizedDescription))

                Button(action: dismiss) {
                    Label("Dismiss", systemImage: "xmark.circle.fill")
                        .labelStyle(.iconOnly)
                        .font(.title)
                        .frame(width: Self.buttonSize, height: Self.buttonSize)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Importing \(batch.names.formatted(.list(type: .and)))")
                        .lineLimit(1)

                    ProgressView(value: batch.progress.fractionCompleted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(action: stop) {
                    Label("Stop", systemImage: "xmark.circle.fill")
                        .labelStyle(.iconOnly)
                        .font(.title)
                        .frame(width: Self.buttonSize, height: Self.buttonSize)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview {
    let progress = ProgressManager(totalCount: 4)
    let _ = progress.setCounts { completed, _ in completed = 2 }

    if let url = URL(string: "http://127.0.0.1:9") {
        ImportBatchRow(
            batch: ImportProgress.Batch(
                id: UUID(),
                manifest: Manifest(sources: ["XPHB", "XMM"]),
                names: ["Player's Handbook (2024)", "Monster Manual (2025)"],
                origin: .site(url),
                progress: progress,
                task: Task {},
            ),
            stop: {},
            dismiss: {},
        )
        .frame(width: 480)
        .padding()
    }
}

#Preview("Failed") {
    if let url = URL(string: "http://127.0.0.1:9") {
        ImportBatchRow(
            batch: ImportProgress.Batch(
                error: ImporterError.unlisted("XMM"),
                id: UUID(),
                manifest: Manifest(sources: ["XMM"]),
                names: ["Monster Manual (2025)"],
                origin: .site(url),
                progress: ProgressManager(totalCount: 1),
                task: Task {},
            ),
            stop: {},
            dismiss: {},
        )
        .frame(width: 480)
        .padding()
    }
}
