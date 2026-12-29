//
//  CategoryDetail.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct CategoryDetail: View {
    @Environment(TopicsTabState.self) private var tabState
    @Environment(CommunityDetailState.self) private var state
    private var loadFailed: Bool { state.failedCategoryTopics.contains(category.id) }
    let category: Category

    var body: some View {
        @Bindable var tabState = tabState
        let subcategories = state.subcategories(of: category)
        let topics = state.categoryTopics[category.id]
        List(selection: $tabState.selectedTopic) {
            if loadFailed, topics != nil { RefreshErrorRow(retry: load) }
            if !subcategories.isEmpty {
                Section {
                    #if os(iOS)
                    CategoryRows(categories: subcategories, isSubcategory: true)
                    #else
                    CategoryRows(categories: subcategories)
                    #endif
                } header: {
                    TopicSectionHeading(title: "Subcategories")
                }
            }
            if let topics {
                if topics.isEmpty {
                    ContentUnavailableView("No Topics", systemImage: "doc.text.image")
                } else {
                    Section {
                        TopicRows(topics: topics)
                    } header: {
                        TopicSectionHeading(title: "Latest Topics")
                    }
                }
            } else {
                LoadingRow(failed: loadFailed, retry: load, label: "Loading latest topics…")
            }
        }
        #if !os(watchOS) && !os(tvOS)
        .listStyle(.plain)
        #endif
        .navigationTitle(category.name)
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task(id: category.id) {
            if topics == nil { await load() }
        }
        #if !os(tvOS)
        .refreshable { await load() }
        #endif
    }

    private func load() async {
        await state.loadTopics(in: category)
    }
}

#Preview {
    NavigationStack {
        CategoryDetail(category: .announcements)
    }
    .environment(TopicsTabState())
    .environment(CommunityDetailState(community: .swift))
}
