//
//  TopicDetail.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import DiscourseKit
import SwiftUI

struct TopicDetail: View {
    @Environment(CommunityDetailState.self) private var state
    #if os(iOS) || os(visionOS) || os(macOS)
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL
    #endif
    @State private var loadFailed = false
    let topicID: Topic.ID

    var body: some View {
        let topic = state.topic(for: topicID)
        ScrollView {
            LazyVStack(alignment: .leading) {
                if let topic {
                    header(topic)
                }
                if let posts = topic?.postStream?.posts {
                    ForEach(posts) { post in
                        Divider().padding(.vertical)
                        if post.actionCode.isEmpty {
                            PostView(post: post)
                        } else {
                            PostActionCodeView(post: post)
                        }
                    }
                    #if os(tvOS)
                    .focusable()
                    #endif
                } else {
                    LoadingRow(failed: loadFailed, retry: load)
                }
            }
            .padding(.horizontal)
        }
        #if !os(tvOS)
        .navigationTitle(topic.map { Text("\(max($0.postsCount - 1, 0)) Replies") } ?? Text(verbatim: ""))
        #endif
        #if os(iOS) || os(visionOS) || os(watchOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
            .task { await load() }
        #if os(iOS) || os(visionOS) || os(macOS)
            .toolbar(id: "topic") {
                if supportsMultipleWindows {
                    ToolbarItem(id: "openWindow", placement: .secondaryAction) {
                        Button("Open In New Window", systemImage: "macwindow.badge.plus") {
                            openWindow(value: TopicRoute(communityID: state.community.id, topicID: topicID))
                        }
                    }
                }
                ToolbarItem(id: "openLink", placement: .secondaryAction) {
                    // A `Link` is always tinted, unlike the other buttons in the toolbar.
                    Button("Open Topic's Link", systemImage: "safari") {
                        openURL(state.url(forTopic: topicID))
                    }
                }
                // TODO: Add more items later eg. Notification level, like, book mark, flag, see likes and so on.
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: state.url(forTopic: topicID))
                }
            }
        #endif
    }

    private func header(_ topic: Topic) -> some View {
        VStack(alignment: .leading) {
            if let category = state.category(for: topic.categoryID) {
                CategoryText(category: category)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            TopicTitleText(topic: topic)
                .font(.title)
                .bold()
            TopicTagsText(tags: topic.tags)
        }
    }

    private func load() async {
        loadFailed = false
        do {
            try await state.updateTopicDetail(id: topicID)
        } catch {
            loadFailed = !Task.isCancelled
        }
    }
}

#Preview {
    NavigationStack {
        TopicDetail(topicID: 8)
    }
    .environment(CommunityDetailState(community: .swift))
    .environment(ThemeManager())
}
