//
//  RecommendCommunityLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/6/10.
//

import Foundation
import OpenSwiftUI

struct RecommendCommunityLabel: View {
    let recommendCommunity: RecommendCommunity

    @Environment(CommunityStore.self) private var communityStore
    @State private var loading = false
    @State private var loadingError = false

    var body: some View {
        HStack {
            Text(recommendCommunity.title)
                .foregroundStyle(.primary)
            Spacer()
            Button {
                Task {
                    loadingError = false
                    loading = true
                    do {
                        let community = try await CommunityManager.shared.createCommunity(recommendCommunity.host)
                        communityStore.add(community)
                    } catch {
                        loadingError = true
                    }
                    loading = false
                }
            } label: {
                if loadingError {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.red)
                } else if loading {
                    ProgressView()
                } else {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.tint)
                }
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    List([RecommendCommunity].recommended) {
        RecommendCommunityLabel(recommendCommunity: $0)
    }
    .environment(CommunityStore.preview)
}
