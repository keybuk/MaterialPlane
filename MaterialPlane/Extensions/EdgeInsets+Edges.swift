//
//  EdgeInsets+Edges.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import SwiftUI

nonisolated extension EdgeInsets {
    func edges(_ edges: Edge.Set) -> Self {
        EdgeInsets(top: edges.contains(.top) ? top : 0,
                   leading: edges.contains(.leading) ? leading : 0,
                   bottom: edges.contains(.bottom) ? bottom : 0,
                   trailing: edges.contains(.trailing) ? trailing : 0)
    }
}
