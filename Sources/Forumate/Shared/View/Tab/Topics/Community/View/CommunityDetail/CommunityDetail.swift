//
//  CommunityDetail.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct CommunityDetail: View {
    @Environment(TopicsTabState.self) private var tabState
    @Environment(CommunityDetailState.self) private var state
    @State private var categoriesFailed = false
    @State private var topicsFailed = false

    var body: some View {
        @Bindable var tabState = tabState
        List(selection: $tabState.selectedTopic) {
            if hasRefreshError {
                RefreshErrorRow(retry: load)
            }
            switch state.viewByType {
            case .categories:
                Section {
                    if let categories = state.categories {
                        if categories.isEmpty {
                            ContentUnavailableView("No Categories", systemImage: "square.grid.2x2")
                        } else {
                            CategoryRows(categories: categories)
                        }
                    } else {
                        LoadingRow(failed: categoriesFailed, retry: loadCategories, label: "Categories")
                    }
                } header: {
                    #if !os(iOS)
                    Text("Categories")
                    #endif
                }
                if state.latestTopics != nil || topicsFailed || state.categories != nil {
                    Section("Latest Topics") {
                        #if os(iOS)
                        latestTopics(showCategory: true)
                        #else
                        latestTopics(showCategory: false)
                        #endif
                    }
                }
            case .latest:
                #if os(iOS)
                latestTopics(showCategory: true)
                #else
                Section("Latest Topics") { latestTopics(showCategory: true) }
                #endif
            #if !os(iOS)
            case .top, .new, .unread, .bookmarks:
                ContentUnavailableView("Unimplemented Feature", systemImage: "hammer")
            #endif
            }
        }
        #if !os(watchOS) && !os(tvOS)
        .listStyle(.plain)
        #endif
        .navigationTitle(state.community.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #elseif os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { ViewByMenuButton() }
        .task {
            // Returning from a thread should not re-rank the list under the reader.
            if state.categories == nil || state.latestTopics == nil { await load() }
        }
        #if !os(tvOS)
        .refreshable { await load() }
        #endif
    }

    private var hasRefreshError: Bool {
        (categoriesFailed && (state.categories != nil || state.viewByType == .latest))
            || (topicsFailed && state.latestTopics != nil)
    }

    @ViewBuilder
    private func latestTopics(showCategory: Bool) -> some View {
        if let topics = state.latestTopics {
            if topics.isEmpty {
                ContentUnavailableView("No Topics", systemImage: "doc.text.image")
            } else {
                TopicRows(topics: topics, showCategory: showCategory)
            }
        } else {
            LoadingRow(failed: topicsFailed, retry: loadTopics, label: "Latest Topics")
        }
    }

    private func load() async {
        // A failed category request must not cancel the independently useful topic list.
        async let categories: Void = loadCategories()
        async let topics: Void = loadTopics()
        _ = await (categories, topics)
    }

    private func loadCategories() async {
        categoriesFailed = false
        do {
            try await state.updateCategories()
        } catch {
            categoriesFailed = !Task.isCancelled
        }
    }

    private func loadTopics() async {
        topicsFailed = false
        do {
            try await state.updateLatestTopics()
        } catch {
            topicsFailed = !Task.isCancelled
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
