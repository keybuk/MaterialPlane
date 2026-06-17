//
//  CreatureList.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import FifthEdition
import SwiftData
import SwiftUI

struct CreatureList: View {
    @Environment(\.modelContext) private var modelContext

    let searchText: String
    let searchClassic: Bool

    private let classicSources = [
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
    private let modernSources = [
        "XPHB",
        "XDMG",
        "XMM",
        "XSAC",
        "DrDe",
        "DrDe-DaS",
        "DrDe-BD",
        "DrDe-TWoO",
        "DrDe-FWtVC",
        "DrDe-TDoN",
        "DrDe-TFV",
        "DrDe-BtS",
        "DrDe-SD",
        "DrDe-ACfaS",
        "DrDe-DotSC",
        "HotB",
        "WttHC",
        "FRAiF",
        "FRHoF",
        "ABH",
        "NF",
        "LFL",
        "EFA",
        "FFotR",
        "XScreen",
        "HFDoMM",
        "UtHftLH",
        "ScoEE",
        "HBTD",
        "BQGT",
    ]

    @Query private var creatureIndexes: [CreatureIndex]

    init(searchText: String, searchClassic: Bool) {
        self.searchText = searchText
        self.searchClassic = searchClassic

        let searchPredicate = #Predicate<CreatureIndex> {
            if !searchText.isEmpty {
                $0.name.localizedStandardContains(searchText)
            } else {
                true
            }
        }
        let importedPredicate = #Predicate<CreatureIndex> {
            $0.contentIndex?.isImported ?? false
        }
        let classicSourcesPredicate = #Predicate<CreatureIndex> {
            classicSources.contains($0.source)
        }
        let modernSourcesPredicate = #Predicate<CreatureIndex> {
            modernSources.contains($0.source)
        }
        let predicate = #Predicate<CreatureIndex> {
            searchPredicate.evaluate($0)
                && importedPredicate.evaluate($0)
                && (searchClassic ? classicSourcesPredicate.evaluate($0) : modernSourcesPredicate.evaluate($0))
        }

        _creatureIndexes = Query(
            filter: predicate,
            sort: [SortDescriptor(\.name)],
        )
    }

    var body: some View {
        List {
            ForEach(creatureIndexes) { creatureIndex in
                CreatureRow(creature: creatureIndex.creature)
                    .draggable(creatureIndex.creature) {
                        Image(nsImage: creatureIndex.creature.tokenImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 50 * CGFloat(creatureIndex.creature.gridSquares),
                                   height: 50 * CGFloat(creatureIndex.creature.gridSquares))
                    }
            }
        }
    }
}

#Preview {
    CreatureList(searchText: "", searchClassic: true)
}
