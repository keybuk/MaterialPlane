//
//  FocusedValues+Entry.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

extension FocusedValues {
    @Entry var camera: Binding<Camera>?
    @Entry var dungeon: Binding<Dungeon>?

    @Entry var selectedTool: Binding<ToolSelection>?
    @Entry var showMapImporter: Binding<Bool>?
    @Entry var showPlayerScreen: Binding<Bool>?
}
