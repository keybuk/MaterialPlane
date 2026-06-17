//
//  Creature+StatBlock.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/29/26.
//

import FifthEdition
import Foundation
import SwiftUI

extension Creature {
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

    var edition: Edition {
        if Self.classicSources.contains(source) {
            .legacy
        } else {
            .modern
        }
    }

    /// Returns the shortened form of the creature's name.
    var theShortName: String {
        get {
            if isNamedCreature {
                shortNamePart
            } else {
                "the \(shortNamePart.lowercased())"
            }
        }
        set {
            if newValue == name {
                shortName = .name
            } else if !newValue.isEmpty {
                shortName = .custom(newValue)
            } else {
                shortName = nil
            }
        }
    }

    private var shortNamePart: String {
        switch shortName {
        case .name: return name
        case let .custom(custom): return custom
        case nil: break
        }

        // Separate "Given Name, the Description", then separate into words.
        let givenName = name.split(separator: ",").first!
        let words = givenName.split(separator: " ")

        let dragonType = words.last!.lowercased()
        if dragonType == "dragon" || dragonType == "dracolich",
           DragonAge(rawValue: words.first!.lowercased()).value != nil
        {
            // Dragons use their type.
            return "\(words.last!)"
        } else if isNamedCreature {
            // Named creatures use their first name.
            return "\(words.first!)"
        } else {
            // Otherwise use the given name.
            return "\(givenName)"
        }
    }
}
