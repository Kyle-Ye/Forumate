//
//  CategoryRows.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import SwiftUI

struct CategoryRows: View {
    @Environment(TopicsTabState.self) private var tabState
    let categories: [Category]

    var body: some View {
        ForEach(categories) { category in
            // Inside a list with a topic selection, a `NavigationLink` with a category value
            // is appended to the enclosing stack twice. Push onto the path explicitly instead.
            Button {
                tabState.selectedCategories.append(category)
            } label: {
                HStack {
                    CategoryLabel(category: category)
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .imageScale(.small)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            #if os(iOS) || os(visionOS) || os(macOS)
            .buttonStyle(.plain)
            #endif
        }
    }
}

#Preview {
    List {
        CategoryRows(categories: [.announcements, .evolution])
    }
    .environment(TopicsTabState())
    .environment(CommunityDetailState(community: .swift))
}
