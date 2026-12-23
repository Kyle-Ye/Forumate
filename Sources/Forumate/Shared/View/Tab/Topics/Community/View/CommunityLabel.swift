//
//  CommunityLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import OpenSwiftUI

struct CommunityLabel: View {
    let community: Community

    var body: some View {
        EqualHeightHStackLayout {
            // Use WebImage for svg image support
            WebImage(url: community.icon) { image in
                image.resizable()
            } placeholder: {
                Image(systemName: "rectangle.3.group.bubble.left")
                    .resizable()
                    .foregroundStyle(.tint)
            }
            .aspectRatio(contentMode: .fit)
            VStack(alignment: .leading) {
                Text(community.title)
                    .font(.system(.body, design: .rounded))
            }
            .lineLimit(1)
        }
    }
}

struct CommunityLabel_Previews: PreviewProvider {
    static var previews: some View {
        List {
            CommunityLabel(community: .swift)
            CommunityLabel(community: .swift)
        }
    }
}
