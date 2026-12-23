//
//  CommunityLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct CommunityLabel: View {
    let community: Community

    @ScaledMetric(relativeTo: .body) private var iconSize = 28

    var body: some View {
        Label {
            Text(community.title)
                .fontDesign(.rounded)
                .lineLimit(1)
        } icon: {
            AsyncImage(url: community.icon) { image in
                image
                    .resizable()
                    .scaledToFit()
                    // Icons with a transparent background are designed for light surfaces.
                    .background(.white)
            } placeholder: {
                Text(community.title.prefix(1))
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.tint)
            }
            .frame(width: iconSize, height: iconSize)
            .clipShape(.rect(cornerRadius: iconSize / 4))
        }
    }
}

#Preview {
    List {
        CommunityLabel(community: .swift)
        CommunityLabel(community: Community(host: URL(string: "https://example.com")!, title: "Example"))
    }
}
