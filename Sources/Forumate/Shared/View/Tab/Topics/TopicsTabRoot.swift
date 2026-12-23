//
//  TopicsTabRoot.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import OpenSwiftUI

struct TopicsTabRoot: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var tabState: TopicsTabState
    @State private var presentNewCommunityView = false

    var body: some View {
        CommunityList()
            .navigationTitle("Communities")
            .osToolbar(id: "topics-root") {
                Button {
                    presentNewCommunityView = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                }
                .buttonStyle(.plain)
            }
            .sheet(isPresented: $presentNewCommunityView) {
                NewCommunity()
            }
    }
}

struct TopicsTabRoot_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            TopicsTabRoot()
        }
        .environmentObject(AppState())
        .environmentObject(TopicsTabState())
        .environment(CommunityStore.preview)
    }
}
