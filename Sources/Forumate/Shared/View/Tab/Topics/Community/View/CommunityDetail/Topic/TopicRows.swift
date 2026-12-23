//
//  TopicRows.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import DiscourseKit
import SwiftUI

struct TopicRows: View {
    @Environment(TopicsTabState.self) private var tabState
    @Environment(CommunityDetailState.self) private var state
    let topics: [Topic]
    var showCategory = false

    var body: some View {
        ForEach(topics) { topic in
            let route = TopicRoute(communityID: state.community.id, topicID: topic.id)
            #if os(tvOS)
            Button { tabState.selectedTopic = route } label: {
                TopicLabel(topic: topic, showCategory: showCategory)
            }
            #else
            NavigationLink(value: route) {
                TopicLabel(topic: topic, showCategory: showCategory)
            }
            #if os(iOS) || os(visionOS) || os(macOS)
            .modifier(TopicContextMenu(route: route))
            #endif
            #endif
        }
    }
}

#if os(iOS) || os(visionOS) || os(macOS)
private struct TopicContextMenu: ViewModifier {
    @Environment(CommunityDetailState.self) private var state
    @Environment(ThemeManager.self) private var themeManager
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @Environment(\.openWindow) private var openWindow
    let route: TopicRoute

    func body(content: Content) -> some View {
        let topicURL = state.url(forTopic: route.topicID)
        content.contextMenu {
            if supportsMultipleWindows {
                Button("Open In New Window", systemImage: "macwindow.badge.plus") {
                    openWindow(value: route)
                }
            }
            Link(destination: topicURL) {
                Label("Open Topic's Link", systemImage: "link")
            }
            ShareLink(item: topicURL)
        } preview: {
            TopicDetail(topicID: route.topicID)
                .frame(idealWidth: 400, idealHeight: 600)
                .environment(state)
                .environment(themeManager)
        }
    }
}
#endif

#Preview {
    List {
        TopicRows(topics: [.test], showCategory: true)
    }
    .environment(TopicsTabState())
    .environment(CommunityDetailState(community: .swift))
    .environment(ThemeManager())
}
