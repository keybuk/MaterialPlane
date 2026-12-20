//
//  LibraryCover.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import SwiftUI

struct LibraryCover: View {
    let item: LibraryItem

    var body: some View {
        VStack {
            // TODO: Use the cover of the book or adventure.
            Color.clear
                .aspectRatio(3 / 4, contentMode: .fit)
                .overlay {
                    Image(.cover)
                        .resizable()
                        .scaledToFill()
                }
                .clipShape(.rect(cornerRadius: 4))
                .shadow(radius: 2)

            Text(item.name)
                .font(.headline)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .contentShape(.rect)
    }
}

#Preview {
    LibraryCover(item: LibraryItem(id: "Content", kind: .book, name: "Content"))
        .frame(width: 150)
        .padding()
}
