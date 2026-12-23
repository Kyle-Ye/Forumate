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
    @State private var loadFailed = false
    let category: Category

    var body: some View {
        @Bindable var tabState = tabState
        let subcategories = state.subcategories(of: category)
        List(selection: $tabState.selectedTopic) {
            if !subcategories.isEmpty {
                Section("Subcategories") {
                    CategoryRows(categories: subcategories)
                }
            }
            Section("Latest Topics") {
                if let topics = state.categoryTopics[category.id] {
                    TopicRows(topics: topics)
                } else {
                    LoadingRow(failed: loadFailed, retry: load)
                }
            }
        }
        #if !os(watchOS) && !os(tvOS)
        .listStyle(.plain)
        #endif
        .navigationTitle(category.name)
        #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
            .task { await load() }
        #if !os(tvOS)
            .refreshable { await load() }
        #endif
    }

    private func load() async {
        loadFailed = false
        do {
            try await state.updateTopics(in: category)
        } catch {
            loadFailed = !Task.isCancelled
        }
    }
}

#Preview {
    NavigationStack {
        CategoryDetail(category: .announcements)
    }
    .environment(TopicsTabState())
    .environment(CommunityDetailState(community: .swift))
}
