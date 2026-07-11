//
//  CreatureView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/3/26.
//

import FifthEdition
import FifthEditionUI
import SwiftUI

struct CreatureView: View {
    private static let classicSources = [
        "PHB",
        "DMG",
        "MM",
        "CoS",
        "EEPC",
        "EET",
        "HotDQ",
        "LMoP",
        "OotA",
        "PotA",
        "RoT",
        "RoTOS",
        "SCAG",
        "SKT",
        "ToA",
        "TLK",
        "ToD",
        "TTP",
        "TftYP",
        "TftYP-AtG",
        "TftYP-DiT",
        "TftYP-TFoF",
        "TftYP-THSoT",
        "TftYP-TSC",
        "TftYP-ToH",
        "TftYP-WPM",
        "VGM",
        "XGE",
        "OGA",
        "MTF",
        "WDH",
        "WDMM",
        "GGR",
        "KKW",
        "LLK",
        "AZfyT",
        "GoS",
        "AI",
        "OoW",
        "ESK",
        "DIP",
        "HftT",
        "DC",
        "SLW",
        "SDW",
        "BGDIA",
        "LR",
        "AL",
        "SAC",
        "ERLW",
        "EFR",
        "RMBRE",
        "RMR",
        "MFF",
        "AWM",
        "IMR",
        "SADS",
        "EGW",
        "ToR",
        "DD",
        "FS",
        "US",
        "MOT",
        "IDRotF",
        "TCE",
        "VRGR",
        "HoL",
        "RtG",
        "AitFR",
        "AitFR-ISF",
        "AitFR-THP",
        "AitFR-AVT",
        "AitFR-DN",
        "AitFR-FCD",
        "WBtW",
        "DoD",
        "MaBJoV",
        "FTD",
        "SCC",
        "SCC-CK",
        "SCC-HfMT",
        "SCC-TMM",
        "SCC-ARiR",
        "MPMM",
        "CRCotN",
        "JttRC",
        "SAiS",
        "AAG",
        "BAM",
        "LoX",
        "DoSI",
        "DSotDQ",
        "KftGV",
        "BGG",
        "PaBTSO",
        "PAitM",
        "SatO",
        "ToFW",
        "MPP",
        "BMT",
        "DMTCRG",
        "QftIS",
        "VEoR",
        "TD",
        "Screen",
        "ScreenWildernessKit",
        "ScreenDungeonKit",
        "ScreenSpelljammer",
        "HF",
        "HFFotM",
        "HFStCM",
        "PaF",
        "CM",
        "NRH",
        "NRH-TCMC",
        "NRH-AVitW",
        "NRH-ASS",
        "NRH-CoI",
        "NRH-TLT",
        "NRH-AWoL",
        "NRH-AT",
        "MGELFT",
        "VD",
        "SjA",
        "HAT-TG",
        "HAT-LMI",
        "GotSF",
        "LK",
        "CoA",
        "PiP",
        "DitLCoT",
        "VNotEE",
        "LRDT",
        "PSA",
        "PSI",
        "PSK",
        "PSZ",
        "PSX",
        "PSD",
        "XMtS",
        "UATheMysticClass",
        "MCV1SC",
        "MCV2DC",
        "MCV3MC",
        "MCV4EC",
        "MisMV1",
        "AATM",
    ]

    let creature: Creature

    var body: some View {
        if Self.classicSources.contains(creature.source) {
            LegacyCreatureStats(creature: creature)
                .tint(.legacyStatBlock)
        } else {
            CreatureStats(creature: creature)
                .tint(.statBlock)
        }
    }
}

#Preview("Modern") {
    let creature = Creature(name: "Adult Red Dragon",
                            source: "XMM",
                            size: [.huge],
                            type: [.dragon])

    ScrollView {
        CreatureView(creature: creature)
    }
}

#Preview("Legacy") {
    let creature = Creature(name: "Adult Red Dragon",
                            source: "MM",
                            size: [.huge],
                            type: [.dragon])

    ScrollView {
        CreatureView(creature: creature)
    }
}
