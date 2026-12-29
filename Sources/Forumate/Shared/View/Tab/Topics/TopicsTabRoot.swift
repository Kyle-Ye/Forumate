//
//  TopicsTabRoot.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftData
import SwiftUI

struct TopicsTabRoot: View {
    @State private var presentNewCommunityView = false
    #if os(iOS)
    @Environment(TopicsTabState.self) private var tabState
    @State private var communityToOpen: Community?
    #endif

    var body: some View {
        #if os(iOS)
        CommunityList(onAdd: { presentNewCommunityView = true })
            .navigationTitle("Communities")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $presentNewCommunityView, onDismiss: openSavedCommunity) {
                NewCommunity { communityToOpen = $0 }
            }
        #else
        CommunityList()
            .navigationTitle("Communities")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        presentNewCommunityView = true
                    } label: {
                        Label("Add Community", systemImage: "plus")
                            .labelStyle(.iconOnly)
                    }
                }
            }
            .sheet(isPresented: $presentNewCommunityView) {
                NewCommunity()
            }
        #endif
    }

    #if os(iOS)
    private func openSavedCommunity() {
        guard let community = communityToOpen else { return }
        communityToOpen = nil
        guard community.modelContext != nil, !community.isDeleted else { return }
        tabState.selectedCommunity = community
        tabState.preferredCompactColumn = .content
    }
    #endif
}

#Preview {
    NavigationStack {
        TopicsTabRoot()
    }
    .environment(TopicsTabState())
    .modelContainer(previewContainer)
}
