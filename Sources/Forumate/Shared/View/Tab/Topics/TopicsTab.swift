//
//  TopicsTab.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct TopicsTab: View {
    @Environment(AppState.self) private var appState
    @AppStorage(SplitViewStyleTypeSetting.self) private var splitViewStyle
    @State private var tabState = TopicsTabState()

    var body: some View {
        NavigationSplitView(
            columnVisibility: $tabState.columnVisibility,
            preferredCompactColumn: $tabState.preferredCompactColumn
        ) {
            TopicsTabRoot()
            #if os(macOS)
                .navigationSplitViewColumnWidth(min: 220, ideal: 240)
            #endif
        } content: {
            NavigationStack(path: $tabState.selectedCategories) {
                if let community = tabState.selectedCommunity {
                    CommunityDetail()
                        .navigationDestination(for: Category.self) { category in
                            CategoryDetail(category: category)
                                .environment(appState.state(for: community))
                        }
                        .environment(appState.state(for: community))
                        .id(community.id)
                } else {
                    ContentUnavailableView {
                        Label("No Community Selected", systemImage: "rectangle.3.group.bubble.left")
                    } actions: {
                        // The system collapses the sidebar at launch when it doesn't fit, e.g. on iPad in portrait.
                        if tabState.columnVisibility != .all {
                            Button("Show Communities") {
                                withAnimation { tabState.columnVisibility = .all }
                            }
                        }
                    }
                }
            }
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 280, ideal: 340)
            #endif
        } detail: {
            NavigationStack {
                if let community = tabState.selectedCommunity, let route = tabState.selectedTopic {
                    TopicDetail(topicID: route.topicID)
                        .environment(appState.state(for: community))
                        .id(route)
                } else {
                    ContentUnavailableView("No Topic Selected", systemImage: "doc.text.image")
                }
            }
        }
        .navigationSplitViewStyleType(splitViewStyle)
        .environment(tabState)
    }
}

#Preview {
    TopicsTab()
        .environment(AppState())
        .environment(ThemeManager())
        .modelContainer(previewContainer)
}
