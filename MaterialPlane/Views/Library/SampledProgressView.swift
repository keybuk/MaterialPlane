//
//  SampledProgressView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/1/27.
//

import Foundation
import SwiftUI

/// A progress bar that looks at its progress a few times a second, rather than observing it.
///
/// A batch takes thousands of steps from several tasks at once, and a view that observes its progress is worked out
/// again at each of them. The steps wait for the view, so the batch slows to the pace of the drawing and all but
/// stops. The progress is read here in a task, and never in `body`, so that no step has a view to wait for.
struct SampledProgressView: View {
    /// Time between looks at the progress.
    private static let interval = Duration.milliseconds(100)

    /// Fraction of the progress that was completed when it was last looked at.
    @State private var fractionCompleted = 0.0

    /// Progress to show.
    private let progress: ProgressManager

    /// Initialize a sampled progress view.
    /// - Parameter progress: Progress to show.
    init(_ progress: ProgressManager) {
        self.progress = progress
    }

    var body: some View {
        ProgressView(value: fractionCompleted)
            .task(id: ObjectIdentifier(progress)) {
                while !Task.isCancelled {
                    fractionCompleted = progress.fractionCompleted
                    try? await Task.sleep(for: Self.interval)
                }
            }
    }
}

#Preview {
    let progress = ProgressManager(totalCount: 4)
    let _ = progress.setCounts { completed, _ in completed = 3 }

    SampledProgressView(progress)
        .padding()
        .frame(width: 200)
}
