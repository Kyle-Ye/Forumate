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
    #if os(iOS)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var repliesFocused: Bool
    #endif
    @State private var loadFailed = false
    let topicID: Topic.ID

    var body: some View {
        reader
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

    #if os(iOS)
    private enum SectionID: Hashable { case replies }

    private var reader: some View {
        let topic = state.topic(for: topicID)
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    if loadFailed, topic?.postStream != nil {
                        RefreshErrorRow(retry: load)
                    }
                    if let topic {
                        TopicDetailHeader(topic: topic, category: state.category(for: topic.categoryID))
                    }
                    if let topic, let posts = topic.postStream?.posts {
                        if let opener = posts.first {
                            let count = state.displayReplyCount(for: topic)
                            let replies = posts.dropFirst()
                            postRow(opener, replyCount: count, jump: replies.isEmpty ? nil : { jumpToReplies(using: proxy) })
                            if !replies.isEmpty {
                                replySection(replies, count: count)
                            }
                        } else {
                            ContentUnavailableView("No Topic Detail", systemImage: "doc.text.image")
                        }
                    } else {
                        LoadingRow(failed: loadFailed, retry: load, label: "Topic Detail")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .refreshable { await load() }
        }
        .navigationTitle(state.community.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func postRow(_ post: Post, replyCount: Int? = nil, jump: (() -> Void)? = nil) -> some View {
        if post.actionCode.isEmpty {
            PostView(post: post, replyCount: replyCount, jumpToReplies: jump)
        } else {
            PostActionCodeView(post: post)
        }
    }

    private func replySection(_ replies: ArraySlice<Post>, count: Int?) -> some View {
        // Keep the scroll and VoiceOver target mounted even while the posts below it are lazy.
        VStack(alignment: .leading, spacing: 18) {
            Divider()
            if count != 0 {
                let title = count.map { Text("\($0) Replies") } ?? Text("Replies")
                title
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($repliesFocused)
            }
            LazyVStack(alignment: .leading, spacing: 18) {
                ForEach(replies) { post in
                    VStack(alignment: .leading, spacing: 18) {
                        if post.id != replies.first?.id {
                            Divider()
                        }
                        postRow(post)
                    }
                }
            }
        }
        .padding(.top, 6)
        .id(SectionID.replies)
    }

    private func jumpToReplies(using proxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .default, completionCriteria: .removed) {
            proxy.scrollTo(SectionID.replies, anchor: .top)
        } completion: {
            repliesFocused = true
        }
    }
    #else
    private var reader: some View {
        let topic = state.topic(for: topicID)
        return ScrollView {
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
        .navigationTitle(topic.flatMap { state.displayReplyCount(for: $0) }.map { Text("\($0) Replies") } ?? Text(verbatim: ""))
        #endif
        #if os(visionOS) || os(watchOS)
        .navigationBarTitleDisplayMode(.inline)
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
    #endif

    private func load() async {
        loadFailed = false
        do {
            try await state.updateTopicDetail(id: topicID)
            #if os(iOS)
            loadFailed = state.topic(for: topicID)?.postStream == nil
            #endif
        } catch {
            loadFailed = !Task.isCancelled
        }
    }
}

#if os(iOS)
private struct TopicDetailHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .subheadline) private var categorySize: CGFloat = 14
    let topic: Topic
    let category: Category?

    private var pinned: Bool { topic.pinned || topic.pinnedGlobally }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if category != nil || pinned || topic.closed {
                ViewThatFits(in: .horizontal) {
                    if !dynamicTypeSize.isAccessibilitySize {
                        HStack(spacing: 0) {
                            categoryLabel
                            Spacer(minLength: 8)
                            status
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        categoryLabel
                        status
                    }
                }
                .foregroundStyle(reduceTransparency ? Color.primary : Color.readingSecondary)
            }
            Text(topic.title)
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
            if !topic.tags.isEmpty {
                TopicTagsText(tags: topic.tags)
            }
        }
    }

    @ViewBuilder
    private var categoryLabel: some View {
        if let category {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: category.color) ?? .readingSecondary)
                    .frame(width: 9, height: 9)
                    .accessibilityHidden(true)
                Text(category.name).font(.system(size: categorySize))
            }
        }
    }

    @ViewBuilder
    private var status: some View {
        if pinned || topic.closed {
            HStack(spacing: 8) {
                if pinned {
                    Label("Pinned", systemImage: "pin.fill")
                }
                if topic.closed {
                    Label("Locked", systemImage: "lock.fill")
                }
            }
            .font(.footnote)
        }
    }
}
#endif

#Preview {
    NavigationStack {
        TopicDetail(topicID: 8)
    }
    .environment(CommunityDetailState(community: .swift))
    .environment(ThemeManager())
}
