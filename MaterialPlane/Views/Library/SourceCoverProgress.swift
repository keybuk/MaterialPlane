//
//  SourceCoverProgress.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/1/27.
//

import Foundation
import SwiftUI

/// Progress of the batch adding a source, shown across its cover with a button to stop it.
///
/// The progress is read here and not by ``SourceCover``, so that each step of a batch draws only this again. A batch
/// takes thousands of steps, and a cover that read the progress would work out the rest of itself at each.
struct SourceCoverProgress: View {
    /// Width and height of the Stop button, which is large enough to tap on a touchscreen.
    private static let stopButtonSize = 28.0

    /// Progress of the batch.
    private let progress: ProgressManager

    /// Action that stops the batch.
    private let stop: () -> Void

    /// Initialize the progress of a source cover.
    /// - Parameters:
    ///   - progress: Progress of the batch adding the source.
    ///   - stop: Action that stops the batch.
    init(progress: ProgressManager, stop: @escaping () -> Void) {
        self.progress = progress
        self.stop = stop
    }

    var body: some View {
        HStack {
            ProgressView(value: progress.fractionCompleted)

            Button(action: stop) {
                Label("Stop", systemImage: "xmark.circle.fill")
                    .labelStyle(.iconOnly)
                    .font(.title)
                    .frame(width: Self.stopButtonSize, height: Self.stopButtonSize)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: .capsule)
    }
}

#Preview {
    let progress = ProgressManager(totalCount: 4)
    let _ = progress.setCounts { completed, _ in completed = 3 }

    SourceCoverProgress(progress: progress, stop: {})
        .padding()
        .frame(width: 200)
}
