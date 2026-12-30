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
    #if os(iOS)
    @FocusState private var searchFocused: Bool
    let onAdd: () -> Void
    #endif

    var body: some View {
        @Bindable var tabState = tabState
        let pinned = communities.filter { $0.pin && matches($0.title, at: $0.host) }
        let unpinned = communities.filter { !$0.pin && matches($0.title, at: $0.host) }
        let recommended = showRecommendCommunity ? recommendedCommunities : []

        List(selection: $tabState.selectedCommunity) {
            #if os(iOS)
            searchField
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .environment(\.defaultMinListRowHeight, 44)
            #endif
            if !pinned.isEmpty {
                section("Pinned Communities", pinned)
            }
            if !unpinned.isEmpty {
                section("My Communities", unpinned)
            }
            if !recommended.isEmpty {
                communitySection("Recommended Communities") {
                    ForEach(recommended) { item in
                        RecommendCommunityLabel(recommendCommunity: item)
                            #if os(iOS)
                            .groupedReadingRow(divider: item.id != recommended.last?.id)
                            #endif
                    }
                }
            }
            #if os(iOS)
            if pinned.isEmpty, unpinned.isEmpty, recommended.isEmpty {
                emptyState
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            #endif
        }
        #if !os(iOS)
        .overlay {
            if pinned.isEmpty, unpinned.isEmpty, recommended.isEmpty {
                if searchText.isEmpty {
                    ContentUnavailableView("No Communities", systemImage: "rectangle.3.group.bubble.left")
                } else {
                    ContentUnavailableView.search
                }
            }
        }
        #endif
        #if os(iOS)
        .listStyle(.insetGrouped)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        // The system header adds 12 points above its text.
        .listSectionSpacing(10)
        .environment(\.defaultMinListRowHeight, 54)
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: tabState.selectedCommunity?.id) { _, selection in
            if selection != nil { searchFocused = false }
        }
        .toolbar {
            if !communities.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                        .labelStyle(.titleOnly)
                        .foregroundStyle(.tint)
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Add Community", systemImage: "plus", action: onAdd)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.tint)
            }
        }
        #elseif os(watchOS)
        .searchable(text: $searchText)
        #elseif !os(tvOS)
        .searchable(text: $searchText, placement: .sidebar)
        #endif
        #if os(visionOS)
        .toolbar {
            if !communities.isEmpty {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
            }
        }
        #endif
    }

    #if os(iOS)
    // Keep the search field in the scroll content. A permanently visible search
    // drawer replaces the large title in the compact split-view sidebar.
    private var searchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search Communities", text: $searchText,
                      prompt: Text("Search Communities").foregroundStyle(Color.readingTag))
                .accessibilityAddTraits(.isSearchField)
                .focused($searchFocused)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit { searchFocused = false }
                .frame(minHeight: 44)
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear Search")
            }
        }
        .font(.body)
        .padding(.leading, 13)
        .padding(.trailing, searchText.isEmpty ? 13 : 0)
        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
    }

    private var emptyState: some View {
        ContentUnavailableView {
            if searchText.isEmpty {
                Label("No Communities", systemImage: "rectangle.3.group.bubble.left")
            } else {
                Label("No Matching Communities", systemImage: "magnifyingglass")
            }
        } actions: {
            if searchText.isEmpty {
                Button(action: onAdd) {
                    Label("Add Community", systemImage: "plus")
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
            } else {
                Button { searchText = "" } label: {
                    Text("Clear Search")
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }
    #endif

    private func communitySection(_ title: LocalizedStringKey, @ViewBuilder rows: () -> some View) -> some View {
        #if os(iOS)
        Section {
            rows()
        } header: {
            CommunitySectionHeader(title: title)
        }
        #else
        Section(title, content: rows)
        #endif
    }

    private func section(_ title: LocalizedStringKey, _ communities: [Community]) -> some View {
        communitySection(title) {
            ForEach(communities) { community in
                CommunityRow(community: community) {
                    #if os(iOS)
                    community.togglePin(in: self.communities)
                    #else
                    community.pin.toggle()
                    #endif
                } onDelete: {
                    delete([community])
                }
                    #if os(iOS)
                    .groupedReadingRow(divider: community.id != communities.last?.id)
                    #endif
            }
            .onDelete { delete($0.map { communities[$0] }) }
            .onMove { move(communities, from: $0, to: $1) }
        }
    }

    private var recommendedCommunities: [RecommendCommunity] {
        [RecommendCommunity].recommended.filter { recommended in
            guard matches(recommended.title, at: recommended.host) else { return false }
            #if os(iOS)
            return CommunityManager.savedCommunity(at: recommended.host, in: communities) == nil
            #else
            return !communities.contains { $0.host == recommended.host }
            #endif
        }
    }

    private func matches(_ title: String, at url: URL?) -> Bool {
        #if os(iOS)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || title.localizedStandardContains(query)
            || url?.host(percentEncoded: false)?.localizedStandardContains(query) == true
        #else
        return searchText.isEmpty || title.localizedStandardContains(searchText)
        #endif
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
        var reordered = communities
        reordered.move(fromOffsets: indices, toOffset: newOffset)
        #if os(iOS)
        if !searchText.isEmpty, let pin = communities.first?.pin {
            // Reorder the visible slots without changing hidden siblings' positions.
            let visible = Set(communities.map(\.id))
            var moved = reordered.makeIterator()
            reordered = self.communities.filter { $0.pin == pin }.map { community in
                visible.contains(community.id) ? (moved.next() ?? community) : community
            }
        }
        #endif
        for (index, community) in reordered.enumerated() {
            community.sortIndex = index
        }
    }
}

#if os(iOS)
struct CommunitySectionHeader: View {
    let title: LocalizedStringKey
    var textColor: Color = .readingTag
    @ScaledMetric(relativeTo: .footnote) private var size: CGFloat = 14
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Text(title)
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(reduceTransparency ? Color.primary : textColor)
            .textCase(nil)
            .lineLimit(nil)
            .frame(minHeight: 20, alignment: .leading)
    }
}
#endif

private struct CommunityRow: View {
    @Environment(TopicsTabState.self) private var tabState
    let community: Community
    let togglePin: () -> Void
    let onDelete: () -> Void

    var body: some View {
        #if os(tvOS)
        Button { tabState.selectedCommunity = community } label: { CommunityLabel(community: community) }
            .contextMenu {
                pinButton
                Button("Remove from List", systemImage: "trash", role: .destructive, action: onDelete)
            }
        #else
        NavigationLink(value: community) {
            CommunityLabel(community: community)
        }
        #if os(iOS)
        .navigationLinkIndicatorVisibility(.visible)
        #endif
        .swipeActions(edge: .leading) {
            pinButton.tint(.orange)
        }
        #if !os(watchOS)
        .contextMenu {
            pinButton
            Button("Remove from List", systemImage: "trash", role: .destructive, action: onDelete)
        }
        #endif
        #endif
    }

    private var pinButton: some View {
        Button(
            community.pin ? "Unpin" : "Pin",
            systemImage: community.pin ? "pin.slash.fill" : "pin.fill"
        ) {
            togglePin()
        }
    }
}

#Preview {
    NavigationStack {
        #if os(iOS)
        TopicsTabRoot()
        #else
        CommunityList()
            .navigationTitle("Forumate")
        #endif
    }
    .environment(TopicsTabState())
    .modelContainer(previewContainer)
}
