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
///
/// A source that has been added has a badge on the corner of its cover, which changes when it has an update. One
/// that is being added or updated has the progress of its batch across it, with a button to stop it. A cover that
/// is selected has a ring around it; the view that holds the cover selects it, and acts on those selected.
struct SourceCover: View {
    /// Shape of a cover, as its width over its height.
    private static let aspectRatio = 3.0 / 4.0

    /// Distance that the badge of a source that has been added sits out from the top right corner of its cover.
    private static let badgeOffset = 8.0

    /// Width of the ring around a cover that is selected.
    private static let selectionWidth = 3.0

    /// Width and height of the Stop button, which is large enough to tap on a touchscreen.
    private static let stopButtonSize = 28.0

    /// Source to display.
    private let source: Source

    /// Cover image, or `nil` to show the identifier of the source in its place.
    private let cover: Image?

    /// Whether the source has been added, or is being.
    private let status: Status

    /// Whether the cover is selected.
    private let isSelected: Bool

    /// Action that stops the batch adding or updating the source.
    private let stop: () -> Void

    /// Initialize a source cover.
    /// - Parameters:
    ///   - source: Source to display.
    ///   - cover: Cover image, or `nil` to show the identifier of the source in its place.
    ///   - status: Whether the source has been added, or is being.
    ///   - isSelected: Whether the cover is selected.
    ///   - stop: Action that stops the batch adding or updating the source.
    init(
        source: Source,
        cover: Image?,
        status: Status,
        isSelected: Bool,
        stop: @escaping () -> Void,
    ) {
        self.source = source
        self.cover = cover
        self.status = status
        self.isSelected = isSelected
        self.stop = stop
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            artwork
                .overlay(alignment: .topTrailing) {
                    switch status {
                    case .added:
                        Label("Added", systemImage: "checkmark.circle.fill")
                            .labelStyle(.iconOnly)
                            .font(.title)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .tint)
                            .offset(x: Self.badgeOffset, y: -Self.badgeOffset)
                    case .available, .importing:
                        EmptyView()
                    case .updatable:
                        Label("Update Available", systemImage: "arrow.up.circle.fill")
                            .labelStyle(.iconOnly)
                            .font(.title)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .green)
                            .offset(x: Self.badgeOffset, y: -Self.badgeOffset)
                    }
                }
                .overlay {
                    if case let .importing(progress) = status {
                        HStack {
                            SampledProgressView(progress)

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
                        .padding(.horizontal, 10)
                    }
                }

            Text(source.name)
                .font(.headline)
                .lineLimit(2, reservesSpace: true)

            Text(source.summary())
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    /// Cover image of the source, or its identifier when it has none.
    private var artwork: some View {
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
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(.tint, lineWidth: Self.selectionWidth)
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

        /// The source is being added or updated by a batch.
        /// - Parameter progress: Progress of the batch.
        case importing(ProgressManager)

        /// The source has been added, and its catalog has an update of it.
        case updatable
    }
}

#Preview {
    SourceCover(
        source: Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
            counts: [.creature: 15],
        ),
        cover: nil,
        status: .available,
        isSelected: false,
        stop: {},
    )
    .frame(width: 160)
    .padding()
}

#Preview("Added") {
    SourceCover(
        source: Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
            counts: [.creature: 15],
        ),
        cover: nil,
        status: .added,
        isSelected: false,
        stop: {},
    )
    .frame(width: 160)
    .padding()
}

#Preview("Updatable") {
    SourceCover(
        source: Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
            counts: [.creature: 15],
        ),
        cover: nil,
        status: .updatable,
        isSelected: false,
        stop: {},
    )
    .frame(width: 160)
    .padding()
}

#Preview("Importing") {
    let progress = ProgressManager(totalCount: 4)
    let _ = progress.setCounts { completed, _ in completed = 2 }

    SourceCover(
        source: Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
            counts: [.creature: 15],
        ),
        cover: nil,
        status: .importing(progress),
        isSelected: false,
        stop: {},
    )
    .frame(width: 160)
    .padding()
}

#Preview("Selected") {
    SourceCover(
        source: Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
            counts: [.creature: 15],
        ),
        cover: nil,
        status: .added,
        isSelected: true,
        stop: {},
    )
    .frame(width: 160)
    .padding()
}
