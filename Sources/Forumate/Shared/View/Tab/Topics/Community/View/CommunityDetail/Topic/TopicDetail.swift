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
    @State private var hasViewport = false
    #endif
    let topicID: Topic.ID
    var loadsOnAppearance = true
    private var loadFailed: Bool { state.failedTopics.contains(topicID) }

    var body: some View {
        reader
            .task(id: topicID) {
                if loadsOnAppearance { await load() }
            }
        #if os(iOS) || os(visionOS) || os(macOS)
            .toolbar(id: "topic") {
                if supportsMultipleWindows {
                    ToolbarItem(id: "openWindow", placement: .secondaryAction) {
                        Button("Open in New Window", systemImage: "macwindow.badge.plus") {
                            openWindow(value: TopicRoute(communityID: state.community.id, topicID: topicID))
                        }
                    }
                }
                ToolbarItem(id: "openLink", placement: .secondaryAction) {
                    // A `Link` is always tinted, unlike the other buttons in the toolbar.
                    Button("Open Topic Link", systemImage: "safari") {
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
        let pages = hasViewport ? state.topicDetails[topicID] : nil
        let count = pages.flatMap { state.displayReplyCount(for: $0.topic) }
        let hasReplies = pages.map { $0.posts.count > 1 || $0.nextID != nil } ?? false
        return ScrollViewReader { proxy in
            ScrollView {
                // Let the scroll view own the lazy stack's changing extent as
                // each HTML post reports its height. A nested lazy stack can
                // leave the last row below the scrollable edge after a bounce.
                LazyVStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 17) {
                        if loadFailed, topic?.postStream != nil {
                            RefreshErrorRow(retry: load)
                        }
                        if let topic {
                            TopicDetailHeader(topic: topic, category: state.category(for: topic.categoryID))
                        }
                        if let opener = pages?.posts.first {
                            postRow(opener, replyCount: count, jump: hasReplies ? { jumpToReplies(using: proxy) } : nil)
                        } else {
                            LoadingRow(failed: loadFailed, retry: load, label: "Loading topic…")
                        }
                    }
                    if let pages, hasReplies {
                        replySection(pages, count: count)
                    }
                }
            }
            // A compact split view may build cached rows before attaching its
            // detail column. Mount their HTML and image tasks once the scroll
            // view has a viewport, without waiting for a network refresh.
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.containerSize.width > 0 && geometry.containerSize.height > 0
            } action: { _, ready in
                if ready { hasViewport = true }
            }
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .contentMargins(.top, 10, for: .scrollContent)
            .contentMargins(.bottom, 24, for: .scrollContent)
            .refreshable { await state.loadTopicDetail(id: topicID, refresh: true) }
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

    @ViewBuilder
    private func replySection(_ pages: TopicPages, count: Int?) -> some View {
        let replies = pages.posts.dropFirst()
        // Anchor the jump and accessibility focus to the heading, not the
        // entire group of variable-height replies below it.
        VStack(alignment: .leading, spacing: 18) {
            Divider()
            if count != 0 {
                let title = count.map { Text("\($0) Replies") } ?? Text("Replies")
                title
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($repliesFocused)
            }
        }
        .padding(.top, 5)
        .id(SectionID.replies)
        ForEach(replies) { post in
            VStack(alignment: .leading, spacing: 18) {
                if post.id != replies.first?.id {
                    Divider()
                }
                postRow(post)
            }
        }
        if let nextID = pages.nextID {
            MoreRepliesRow(pages: pages)
                .id(nextID)
        }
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
                    LoadingRow(failed: loadFailed, retry: load, label: "Loading topic…")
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
        await state.loadTopicDetail(id: topicID)
    }
}

#if os(iOS)
private struct MoreRepliesRow: View {
    let pages: TopicPages
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        VStack(spacing: 0) {
            if pages.posts.count > 1 { Divider() }
            Group {
                if pages.failed {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 4) { errorAndRetry }
                            .fixedSize(horizontal: true, vertical: false)
                        VStack(spacing: 4) { errorAndRetry }
                    }
                } else {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small).accessibilityHidden(true)
                        Text("Loading more replies…")
                    }
                }
            }
            .font(.subheadline)
            .multilineTextAlignment(.center)
            .foregroundStyle(reduceTransparency ? Color.primary : Color.readingSecondary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, 8)
        }
        // A lazy stack may construct off-screen rows while HTML is sizing.
        // Only paginate once this particular gap reaches the viewport.
        .onScrollVisibilityChange(threshold: 0.01) { visible in
            if visible { Task { await pages.loadNext() } }
        }
        .id(ObjectIdentifier(pages))
    }

    @ViewBuilder
    private var errorAndRetry: some View {
        Text("Couldn’t load more replies")
        Button {
            Task { await pages.loadNext(retry: true) }
        } label: {
            Text("Retry")
                .fontWeight(.semibold)
                .foregroundStyle(.tint)
                .padding(.horizontal, 8)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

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
