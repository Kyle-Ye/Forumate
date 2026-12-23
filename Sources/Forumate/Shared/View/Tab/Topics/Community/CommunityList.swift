//
//  CommunityList.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftData
import SwiftUI

struct CommunityList: View {
    @Environment(TopicsTabState.self) private var tabState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Community.sortIndex, animation: .default) private var communities: [Community]
    @AppStorage(ShowRecommendCommunity.self) private var showRecommendCommunity
    @State private var searchText = ""

    var body: some View {
        @Bindable var tabState = tabState
        let pinned = communities.filter { $0.pin && matches($0.title) }
        let unpinned = communities.filter { !$0.pin && matches($0.title) }
        let recommended = showRecommendCommunity ? recommendedCommunities : []

        List(selection: $tabState.selectedCommunity) {
            if !pinned.isEmpty {
                section("Pinned Communities", pinned)
            }
            if !unpinned.isEmpty {
                section("My Communities", unpinned)
            }
            if !recommended.isEmpty {
                Section("Recommended Communities") {
                    ForEach(recommended) { RecommendCommunityLabel(recommendCommunity: $0) }
                }
            }
        }
        .overlay {
            if pinned.isEmpty, unpinned.isEmpty, recommended.isEmpty {
                if searchText.isEmpty {
                    ContentUnavailableView("No Communities", systemImage: "rectangle.3.group.bubble.left")
                } else {
                    ContentUnavailableView.search
                }
            }
        }
        #if os(watchOS)
        .searchable(text: $searchText)
        #elseif !os(tvOS)
        .searchable(text: $searchText, placement: .sidebar)
        #endif
        #if os(iOS) || os(visionOS)
        .toolbar {
            if !communities.isEmpty {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
            }
        }
        #endif
    }

    private func section(_ title: LocalizedStringKey, _ communities: [Community]) -> some View {
        Section(title) {
            ForEach(communities) { community in
                CommunityRow(community: community) { delete([community]) }
            }
            .onDelete { delete($0.map { communities[$0] }) }
            .onMove { move(communities, from: $0, to: $1) }
        }
    }

    private var recommendedCommunities: [RecommendCommunity] {
        [RecommendCommunity].recommended.filter { recommended in
            matches(recommended.title) && !communities.contains { $0.host == recommended.host }
        }
    }

    private func matches(_ title: String) -> Bool {
        searchText.isEmpty || title.localizedStandardContains(searchText)
    }

    private func delete(_ communities: [Community]) {
        for community in communities {
            if tabState.selectedCommunity == community {
                tabState.selectedCommunity = nil
            }
            modelContext.delete(community)
        }
    }

    private func move(_ communities: [Community], from indices: IndexSet, to newOffset: Int) {
        var communities = communities
        communities.move(fromOffsets: indices, toOffset: newOffset)
        for (index, community) in communities.enumerated() {
            community.sortIndex = index
        }
    }
}

private struct CommunityRow: View {
    @Environment(TopicsTabState.self) private var tabState
    let community: Community
    let onDelete: () -> Void

    var body: some View {
        #if os(tvOS)
        Button { tabState.selectedCommunity = community } label: { CommunityLabel(community: community) }
            .contextMenu {
                pinButton
                Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
            }
        #else
        NavigationLink(value: community) {
            CommunityLabel(community: community)
        }
        .swipeActions(edge: .leading) {
            pinButton.tint(.orange)
        }
        #if !os(watchOS)
        .contextMenu {
            pinButton
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
        #endif
        #endif
    }

    private var pinButton: some View {
        Button(
            community.pin ? "Unpin" : "Pin",
            systemImage: community.pin ? "pin.slash.fill" : "pin.fill"
        ) {
            community.pin.toggle()
        }
    }
}

#Preview {
    NavigationStack {
        CommunityList()
            .navigationTitle("Forumate")
    }
    .environment(TopicsTabState())
    .modelContainer(previewContainer)
}
