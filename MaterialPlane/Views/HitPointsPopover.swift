//
//  HitPointsPopover.swift
//  MaterialPlane
//

import OrderedCollections
import SwiftUI

/// Popover to damage or heal a token, or change its hit point maximum.
struct HitPointsPopover: View {
    @Environment(\.dismiss) private var dismiss

    let dungeon: Dungeon
    let key: Dungeon.Key

    @State private var amount: Int?
    @State private var maximum: Int?

    private var hitPoints: Token.HitPoints? {
        dungeon.tokens[key]?.hitPoints
    }

    var body: some View {
        Form {
            if hitPoints != nil {
                TextField("Amount", value: $amount, format: .number, prompt: Text("0"))
                    .onSubmit(damage)

                HStack {
                    Button("Heal", action: heal)
                    Button("Damage", action: damage)
                        .buttonStyle(.borderedProminent)
                }
                .disabled((amount ?? 0) <= 0)
                .frame(maxWidth: .infinity, alignment: .trailing)

                Divider()
            }

            TextField("Maximum", value: $maximum, format: .number, prompt: Text("0"))
                .onSubmit(setMaximum)
        }
        .monospacedDigit()
        .frame(width: 200)
        .padding()
        .onAppear {
            maximum = hitPoints?.maximum
        }
    }

    private func damage() {
        guard let amount, amount > 0 else { return }
        dungeon.damage(amount, forKey: key)
        dismiss()
    }

    private func heal() {
        guard let amount, amount > 0 else { return }
        dungeon.heal(amount, forKey: key)
        dismiss()
    }

    private func setMaximum() {
        guard let maximum, maximum != hitPoints?.maximum else { return }
        dungeon.setHitPointMaximum(maximum, forKey: key)
        // Undo isn't reachable from the popover, since it has its own window, so close it after each change.
        dismiss()
    }
}
