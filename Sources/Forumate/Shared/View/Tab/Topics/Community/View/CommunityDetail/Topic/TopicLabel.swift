//
//  TopicLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import DiscourseKit
import Foundation
import OpenSwiftUI

struct TopicLabel: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var tabState: TopicsTabState
    @EnvironmentObject private var state: CommunityDetailState
    #if os(iOS) || os(macOS)
    @Environment(ThemeManager.self) private var themeManager
    #endif

    let topic: Topic
    let showCategory: Bool
    
    init(topic: Topic, showCategory: Bool = false) {
        self.topic = topic
        self.showCategory = showCategory
    }
    
    #if os(iOS) || os(visionOS) || os(macOS)
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL
    private var topicURL: URL {
        state.community.host.appending(components: "t", topic.id.description)
    }
    #endif

    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            categoryInfo
            titleInfo
            tagInfo
            authorInfo
            extensionInfo
        }
        #if os(iOS) || os(visionOS) || os(macOS)
        .contextMenu {
            if supportsMultipleWindows {
                Button {
                    openWindow(value: TopicDetailWindowModel(topic: topic, communityID: state.community.id))
                } label: {
                    Label("Open In New Window", systemImage: "macwindow.badge.plus")
                }
            }
            Button {
                openURL(topicURL)
            } label: {
                Label("Open Topic's Link", systemImage: "link")
            }
            Divider()
            Button {
                // TODO: Mark as read feature unimplemented
                state.unimplementedToast.toggle()
            } label: {
                Label("Mark As Read", systemImage: "doc.text.image")
            }
        } preview: {
            // FIXME: The size for the preview is not correct.
            TopicDetail(topic: topic)
                .frame(maxHeight: 800)
                .environmentObject(appState)
                .environmentObject(tabState)
                .environmentObject(state)
            #if os(iOS) || os(macOS)
                .environment(themeManager)
            #endif
        }
        #endif
    }
    
    @State private var unimplementedToast = false
    
    @ViewBuilder
    var categoryInfo: some View {
        if showCategory,
           let category = state.category(appState: appState, for: topic.categoryID) {
            CategoryText(category: category)
                .lineLimit(1)
                .foregroundStyle(.secondary)
                .font(.caption)
        }
    }
    
    var titleInfo: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if topic.closed {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if topic.pinned || topic.pinnedGlobally {
                Image(systemName: "pin.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(topic.title)
                .bold()
                .layoutPriority(1)
        }
    }
    
    var tagInfo: some View {
        HFlow(spacing: 4) {
            ForEach(topic.tags, id: \.self) { tag in
                TagView(tag.name)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    @Environment(\.font) private var font

    @ViewBuilder
    var authorInfo: some View {
        if let op = topic.op,
           let avatarURL = state.avatarURL(for: op.userID),
           let name = state.username(for: op.userID) {
            HStack(spacing: 5) {
                Text("by")
                    .layoutPriority(-1)
                Image(systemName: "circle.fill")
                    .foregroundStyle(.clear)
                    .overlay {
                        AsyncImage(url: avatarURL) { image in
                            image.resizable()
                        } placeholder: {
                            Color.gray
                        }
                        .clipShape(Circle())
                    }
                Text(name)
            }
            .bold()
            .foregroundStyle(.secondary)
            .font(.footnote)
            .lineLimit(1)
        }
    }

    var extensionInfo: some View {
        HStack {
            HStack(spacing: 2) {
                Image(systemName: "message")
                Text(topic.postsCount.description)
            }
            HStack(spacing: 2) {
                Image(systemName: "calendar.badge.clock")
                Text("\(topic.lastPostedAt.formattedText) · \(topic.lastPosterUsername)")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .padding(.top, 4)
    }
}

struct TopicLabel_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            List {
                TopicLabel(topic: .test)
            }
            .listStyle(.plain)
        }
        .environmentObject(AppState())
        .environmentObject(TopicsTabState())
        .environmentObject(CommunityDetailState(community: .swift))
    }
}
