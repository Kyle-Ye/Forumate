//
//  TopicsTab.swift
//  ForumateTV
//
//  Created by Kyle on 2023/11/22.
//

import SwiftUI

struct TopicsTab: View {
    @StateObject var tabState = TopicsTabState()

    var body: some View {
        TopicsTabRoot()
            .navigationDestination(item: $tabState.selectedCommunity) { community in
                CommunityDetail(community: community)
                    .environmentObject(tabState)
                    .navigationDestination(for: Category.self) { category in
                        CategoryDetail(category: category)
                            .environmentObject(tabState)
                            .environmentObject(CommunityDetailState(community: community))
                    }
                    .navigationDestination(item: $tabState.selectedTopic) { topic in
                        TopicDetail(topic: topic)
                            .environmentObject(tabState)
                            .environmentObject(CommunityDetailState(community: community))
                            .id(topic.id)
                    }
                    .id(community.id)
            }
            .onChange(of: tabState.selectedCommunity) { _, _ in
                tabState.selectedCategories.removeAll()
                tabState.selectedTopic = nil
            }
            .environmentObject(tabState)
    }
}

#Preview {
    TopicsTab()
        .environmentObject(AppState())
}
