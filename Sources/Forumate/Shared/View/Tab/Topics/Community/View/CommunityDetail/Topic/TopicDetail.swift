//
//  TopicDetail.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import DiscourseKit
import Foundation
import OpenSwiftUI

struct TopicDetail: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var state: CommunityDetailState

    #if os(iOS) || os(visionOS) || os(macOS)
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL
    private var topicURL: URL {
        state.community.host.appending(components: "t", topic.id.description)
    }
    #endif
    @State var topic: Topic

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading) {
                categoryInfo
                titleInfo
                tagInfo
                if let postStream = topic.postStream {
                    ForEach(postStream.posts, id: \.id) { post in
                        Divider().padding(.vertical)
                        if post.actionCode.isEmpty {
                            PostView(post: post)
                        } else {
                            PostActionCodeView(post: post)
                        }
                    }
                } else {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .padding(.vertical, 32)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
        .navigationTitle("\(topic.replyCount) Replies")
        #if os(iOS) || os(visionOS) || os(watchOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
            .task {
                if topic.postStream == nil,
                   let newTopic = try? await state.fetchTopicDetail(id: topic.id) {
                    await MainActor.run {
                        topic = newTopic
                    }
                }
            }
        #if os(iOS) || os(visionOS) || os(macOS)
            .osToolbar(id: "topic-\(topic.id)") {
                HStack(spacing: 14) {
                    Button {
                        openURL(topicURL)
                    } label: {
                        Image(systemName: "safari")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.tint)
                    }
                    .buttonStyle(.plain)
                    ShareLink(item: topicURL)
                }
            }
        #endif
    }

    @ViewBuilder
    var categoryInfo: some View {
        if let category = state.category(appState: appState, for: topic.categoryID) {
            CategoryText(category: category)
                .lineLimit(1)
                .foregroundStyle(.secondary)
                .padding(.bottom, 4)
        }
    }

    var titleInfo: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if topic.closed {
                Image(systemName: "lock.fill")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            if topic.pinned || topic.pinnedGlobally {
                Image(systemName: "pin.fill")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            Text(topic.title)
                .bold()
                .font(.title2)
        }
    }

    var tagInfo: some View {
        HFlow(spacing: 4) {
            ForEach(topic.tags, id: \.self) { tag in
                TagView(tag.name)
            }
        }
    }
}

struct TopicDetail_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            TopicDetail(topic: .test)
        }
        .environmentObject(AppState())
        .environmentObject(TopicsTabState())
        .environmentObject(CommunityDetailState(community: .swift))
    }
}
