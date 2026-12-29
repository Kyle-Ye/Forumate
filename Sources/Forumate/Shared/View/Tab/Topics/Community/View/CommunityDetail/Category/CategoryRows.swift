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
    #if os(iOS)
    @Environment(CommunityDetailState.self) private var state
    var isSubcategory = false
    #endif

    var body: some View {
        ForEach(categories) { category in
            // Inside a list with a topic selection, a `NavigationLink` with a category value
            // is appended to the enclosing stack twice. Push onto the path explicitly instead.
            Button {
                tabState.selectedCategories.append(category)
            } label: {
                #if os(iOS)
                CategoryLabel(
                    category: category,
                    childCount: state.subcategories(of: category).count,
                    isSubcategory: isSubcategory
                )
                #else
                HStack {
                    CategoryLabel(category: category)
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .imageScale(.small)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
                #endif
            }
            #if os(iOS)
            .readingListRow(divider: category.id != categories.last?.id, top: 0, bottom: 0, horizontal: isSubcategory ? 14 : 18)
            #endif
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
