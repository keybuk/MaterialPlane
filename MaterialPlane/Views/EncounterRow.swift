//
//  EncounterRow.swift
//  MaterialPlane
//

import AppKit
import FifthEdition
import OrderedCollections
import SwiftUI

/// Row of the encounter list showing a token's initiative and hit points.
struct EncounterRow: View {
    let dungeon: Dungeon
    let key: Dungeon.Key

    /// Whether the token is out of initiative order with a neighbor.
    let isOutOfOrder: Bool

    @State private var showHitPoints = false

    private var token: Token? {
        dungeon.tokens[key]
    }

    private var tokenURL: URL? {
        if let token {
            dungeon.url(for: token)
        } else {
            nil
        }
    }

    private var initiative: Binding<Int?> {
        Binding {
            token?.initiative
        } set: { initiative in
            guard initiative != token?.initiative else { return }
            dungeon.setInitiative(initiative, forKey: key)
        }
    }

    var body: some View {
        HStack {
            TextField("Initiative", value: initiative, format: .number, prompt: Text("—"))
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 36)
                .foregroundStyle(isOutOfOrder ? Color.orange : Color.primary)
                .help(isOutOfOrder ? "Out of initiative order" : "Initiative")

            TokenImage(url: tokenURL)
                .frame(width: 32, height: 32)

            Text(token?.creature?.name ?? "Token")
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()

            Button {
                showHitPoints = true
            } label: {
                HitPointsLabel(hitPoints: token?.hitPoints)
            }
            .buttonStyle(.borderless)
            .help("Damage or heal")
            .popover(isPresented: $showHitPoints, arrowEdge: .trailing) {
                HitPointsPopover(dungeon: dungeon, key: key)
            }
        }
        .listRowBackground(isOutOfOrder ? Color.orange.opacity(0.2) : nil)
    }
}

/// Current and maximum hit points.
struct HitPointsLabel: View {
    let hitPoints: Token.HitPoints?

    var body: some View {
        if let hitPoints {
            Text("\(hitPoints.current)/\(hitPoints.maximum)")
                .monospacedDigit()
                .foregroundStyle(hitPoints.current == 0 ? Color.red : Color.primary)
        } else {
            Text("— HP")
                .foregroundStyle(.secondary)
        }
    }
}

/// Image of a token, loaded from a file.
struct TokenImage: View {
    let url: URL?

    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Circle()
                    .fill(.quaternary)
            }
        }
        .task(id: url) {
            if let url {
                image = NSImage(contentsOf: url)
            } else {
                image = nil
            }
        }
    }
}
