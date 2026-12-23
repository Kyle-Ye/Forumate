//
//  CommunityDetail.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import DiscourseKit
import OpenSwiftUI

struct CommunityDetail: View {
    init(community: Community) {
        _state = StateObject(wrappedValue: CommunityDetailState(community: community))
    }

    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var tabState: TopicsTabState
    @StateObject private var state: CommunityDetailState

    var body: some View {
        List {
            switch state.viewByType {
            case .categories:
                CategoryListView()
                LatestTopicsView(showCategory: false)
            case .latest:
                LatestTopicsView(showCategory: true)
            default:
                Section {
                    Text("Unimplemented Feature")
                } header: {
                    CommunitySectionHeader(text: state.viewByType.rawValue.uppercased())
                }
            }
        }
        .listStyle(.plain)
        .osToolbar(id: "community-\(state.community.id)-\(state.viewByType.rawValue)") {
            ViewByMenuButton()
                .environmentObject(state)
        }
        .navigationTitle(state.community.title)
        .environmentObject(state)
        .toast(isPresented: $state.unimplementedToast) {
            Label("Unimplemented Feature", systemImage: "paperplane")
                .foregroundStyle(.white)
                .tint(Color.accentColor.opacity(0.8))
        }
    }
}

#Preview {
    NavigationStack {
        CommunityDetail(community: .swift)
    }
    .environmentObject(AppState())
    .environmentObject(TopicsTabState())
}
