//
//  SourceCover.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import SwiftUI

/// Cover of a source that a catalog offers, with its name, what it holds and whether it has been added.
struct SourceCover: View {
    /// Shape of a cover, as its width over its height.
    private static let aspectRatio = 3.0 / 4.0

    /// Source to display.
    private let source: Source

    /// Cover image, or `nil` to show the identifier of the source in its place.
    private let cover: Image?

    /// Whether the source has been added, or is being.
    private let status: Status

    /// Action that adds the source.
    private let add: () -> Void

    /// Action that stops the batch adding the source.
    private let stop: () -> Void

    /// Initialize a source cover.
    /// - Parameters:
    ///   - source: Source to display.
    ///   - cover: Cover image, or `nil` to show the identifier of the source in its place.
    ///   - status: Whether the source has been added, or is being.
    ///   - add: Action that adds the source.
    ///   - stop: Action that stops the batch adding the source.
    init(
        source: Source,
        cover: Image?,
        status: Status,
        add: @escaping () -> Void,
        stop: @escaping () -> Void,
    ) {
        self.source = source
        self.cover = cover
        self.status = status
        self.add = add
        self.stop = stop
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Color.clear
                .aspectRatio(Self.aspectRatio, contentMode: .fit)
                .overlay {
                    if let cover {
                        cover
                            .resizable()
                            .scaledToFill()
                    } else {
                        Text(source.identifier)
                            .font(.title3.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
                .background(.quaternary)
                .clipShape(.rect(cornerRadius: 6))

            Text(source.name)
                .font(.headline)
                .lineLimit(2, reservesSpace: true)

            Text(source.summary())
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            switch status {
            case .added:
                Label("Added", systemImage: "checkmark")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case .available:
                Button("Add", action: add)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
            case let .importing(progress):
                HStack {
                    ProgressView(value: progress.fractionCompleted)

                    Button("Stop", systemImage: "stop.circle.fill", action: stop)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

extension SourceCover {
    /// Whether a source has been added, or is being.
    enum Status {
        /// The source has been added.
        case added

        /// The source can be added.
        case available

        /// The source is being added by a batch.
        /// - Parameter progress: Progress of the batch.
        case importing(ProgressManager)
    }
}

#Preview {
    SourceCover(
        source: Source(
            name: "Monster Manual (2025)",
            identifier: "XMM",
            kind: .book(.core),
            counts: [.creature: 503, .item: 2],
        ),
        cover: nil,
        status: .available,
        add: {},
        stop: {},
    )
    .frame(width: 160)
    .padding()
}

#Preview("Added") {
    SourceCover(
        source: Source(
            name: "Monster Manual (2025)",
            identifier: "XMM",
            kind: .book(.core),
            counts: [.creature: 503, .item: 2],
        ),
        cover: nil,
        status: .added,
        add: {},
        stop: {},
    )
    .frame(width: 160)
    .padding()
}

#Preview("Importing") {
    SourceCover(
        source: Source(
            name: "Monster Manual (2025)",
            identifier: "XMM",
            kind: .book(.core),
            counts: [.creature: 503, .item: 2],
        ),
        cover: nil,
        status: .importing(ProgressManager(totalCount: 4)),
        add: {},
        stop: {},
    )
    .frame(width: 160)
    .padding()
}
