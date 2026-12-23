//
//  CommunityDetail.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import DiscourseKit
import SwiftUI

struct CommunityDetail: View {
    @Environment(TopicsTabState.self) private var tabState
    @Environment(CommunityDetailState.self) private var state
    @State private var loadFailed = false

    var body: some View {
        @Bindable var tabState = tabState
        List(selection: $tabState.selectedTopic) {
            switch state.viewByType {
            case .categories:
                Section("Categories") {
                    if let categories = state.categories {
                        CategoryRows(categories: categories)
                    } else {
                        LoadingRow(failed: loadFailed, retry: load)
                    }
                }
                latestTopics(showCategory: false)
            case .latest:
                latestTopics(showCategory: true)
            case .top, .new, .unread, .bookmarks:
                ContentUnavailableView("Unimplemented Feature", systemImage: "hammer")
            }
        }
        #if !os(watchOS) && !os(tvOS)
        .listStyle(.plain)
        #endif
        .navigationTitle(state.community.title)
        #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
            .toolbar {
//                #if !os(macOS)
//                AccountMenuButton()
//                #endif
                ViewByMenuButton()
            }
            .task { await load() }
        #if !os(tvOS)
            .refreshable { await load() }
        #endif
    }

    private func latestTopics(showCategory: Bool) -> some View {
        Section("Latest Topics") {
            if let topics = state.latestTopics {
                TopicRows(topics: topics, showCategory: showCategory)
            } else {
                LoadingRow(failed: loadFailed, retry: load)
            }
        }
    }

    private func load() async {
        loadFailed = false
        do {
            async let categories: Void = state.updateCategories()
            async let topics: Void = state.updateLatestTopics()
            _ = try await (categories, topics)
        } catch {
            loadFailed = !Task.isCancelled
        }
    }
}

#Preview {
    NavigationStack {
        CommunityDetail()
    }
    .environment(TopicsTabState())
    .environment(CommunityDetailState(community: .swift))
}
