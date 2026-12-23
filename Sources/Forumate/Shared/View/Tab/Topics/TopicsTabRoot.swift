//
//  TopicsTabRoot.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct TopicsTabRoot: View {
    @State private var presentNewCommunityView = false

    var body: some View {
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
    }
}

#Preview {
    NavigationStack {
        TopicsTabRoot()
    }
    .environment(TopicsTabState())
    .modelContainer(previewContainer)
}
