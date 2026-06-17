//
//  SettingsView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 6/1/26.
//

import SwiftUI

struct SettingsView: View {
    ///    @AppStorage("abilitiesStyle") private var abilitiesStyle: CreatureView.AbilitiesStyle = .physicalLeft
    @AppStorage("statBlockStyle") private var statBlockStyle: CreatureView.StatBlockStyle = .creature

    var body: some View {
        Form {
            Picker(selection: $statBlockStyle) {
                Text("Appropriate for monster")
                    .tag(CreatureView.StatBlockStyle.creature)
                Text("2024 (5.5e)")
                    .tag(CreatureView.StatBlockStyle.modern)
                Text("2014 (5e)")
                    .tag(CreatureView.StatBlockStyle.legacy)
            } label: {
                Text("Stat block style:")
            }

//            Picker(selection: $abilitiesStyle) {
//                Text("On top (as printed in books)")
//                    .tag(CreatureView.AbilitiesStyle.physicalTop)
//                Text("On left (as D&D Beyond)")
//                    .tag(CreatureView.AbilitiesStyle.physicalLeft)
//            } label: {
//                Text("Physical ability scores:")
//            }
//            .disabled(statBlockStyle == .legacy)
        }
        .scenePadding()
    }
}

#Preview {
    SettingsView()
}
