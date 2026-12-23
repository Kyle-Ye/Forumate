//
//  TopicsTab.swift
//  Forumate
//
//  Created by Kyle on 2023/11/22.
//

import SwiftUI

/// tvOS can't move focus into the sidebar of a split view inside a tab, so columns are presented as a stack.
struct TopicsTab: View {
    @Environment(AppState.self) private var appState
    @State private var tabState = TopicsTabState()

    var body: some View {
        NavigationStack(path: $tabState.stackPath) {
            TopicsTabRoot()
                .navigationDestination(for: TopicsTabState.Destination.self) { destination in
                    if let community = tabState.selectedCommunity {
                        Group {
                            switch destination {
                            case .community: CommunityDetail()
                            case let .category(category): CategoryDetail(category: category)
                            case let .topic(route): TopicDetail(topicID: route.topicID)
                            }
                        }
                        .environment(appState.state(for: community))
                    }
                }
        }
        .environment(tabState)
    }
}

#Preview {
    TopicsTab()
        .environment(AppState())
        .environment(ThemeManager())
        .modelContainer(previewContainer)
}
