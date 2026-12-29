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
    var loadsOnAppearance = true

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
                        LoadingRow(failed: state.categoriesFailed, retry: state.loadCategories, label: "Loading categories…")
                    }
                } header: {
                    #if !os(iOS)
                    Text("Categories")
                    #endif
                }
                if let topics = state.latestTopics, !topics.isEmpty {
                    Section {
                        #if os(iOS)
                        TopicRows(topics: topics, showCategory: true)
                        #else
                        TopicRows(topics: topics)
                        #endif
                    } header: {
                        TopicSectionHeading(title: "Latest Topics")
                    }
                } else if state.topicsFailed || state.categories != nil || state.latestTopics != nil {
                    latestTopics(showCategory: true)
                }
            case .latest:
                #if os(iOS)
                latestTopics(showCategory: true)
                #else
                Section("Latest Topics") { latestTopics(showCategory: true) }
                #endif
            #if !os(iOS)
            case .top, .new, .unread, .bookmarks:
                ContentUnavailableView("This view isn’t available yet. Choose Categories or Latest.", systemImage: "hammer")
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
        .task(id: state.community.id) {
            if loadsOnAppearance { await state.loadOverview() }
        }
        #if !os(tvOS)
        .refreshable { await load() }
        #endif
    }

    private var hasRefreshError: Bool {
        (state.categoriesFailed && (state.categories != nil || state.viewByType == .latest))
            || (state.topicsFailed && state.latestTopics != nil)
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
            LoadingRow(failed: state.topicsFailed, retry: state.loadLatestTopics, label: "Loading latest topics…")
        }
    }

    private func load() async {
        await state.loadOverview(refresh: true)
    }
}

/// Use the category description color while leaving the native section metrics intact.
struct TopicSectionHeading: View {
    let title: LocalizedStringKey
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Text(title)
            #if os(iOS)
            .foregroundStyle(reduceTransparency ? Color.primary : Color.readingSecondary)
            #endif
    }
}

#Preview {
    NavigationStack {
        CommunityDetail()
    }
    .environment(TopicsTabState())
    .environment(CommunityDetailState(community: .swift))
}
