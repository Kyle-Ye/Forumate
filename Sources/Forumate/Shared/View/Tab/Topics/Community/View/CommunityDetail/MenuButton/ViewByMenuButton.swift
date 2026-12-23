//
//  ViewByMenuButton.swift
//  Forumate
//
//  Created by Kyle on 2023/5/21.
//

import SwiftUI

struct ViewByMenuButton: View {
    @Environment(CommunityDetailState.self) private var state

    var body: some View {
        @Bindable var state = state
        let picker = Picker("View By Type", systemImage: "line.3.horizontal.decrease", selection: $state.viewByType) {
            ForEach(CommunityDetailState.ViewByType.allCases, id: \.self) { type in
                Text(type.title).tag(type)
            }
        }
        #if os(watchOS)
        picker.pickerStyle(.navigationLink)
        #else
        Menu("View By Type", systemImage: "line.3.horizontal.decrease") {
            picker.pickerStyle(.inline)
        }
        #endif
    }
}

extension CommunityDetailState.ViewByType {
    var title: LocalizedStringKey {
        switch self {
        case .categories: "Categories"
        case .latest: "Latest"
        case .top: "Top"
        case .new: "New"
        case .unread: "Unread"
        case .bookmarks: "Bookmarks"
        }
    }
}

#Preview {
    ViewByMenuButton()
        .environment(CommunityDetailState(community: .swift))
}
