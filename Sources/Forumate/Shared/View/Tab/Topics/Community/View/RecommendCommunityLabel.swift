//
//  RecommendCommunityLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/6/10.
//

import SwiftData
import SwiftUI

struct RecommendCommunityLabel: View {
    let recommendCommunity: RecommendCommunity

    @Environment(\.modelContext) private var context
    @State private var loading = false
    @State private var loadingError = false

    var body: some View {
        Button(action: addCommunity) {
            HStack {
                Text(recommendCommunity.title)
                    .foregroundStyle(.primary)
                Spacer()
                if loading {
                    ProgressView()
                } else {
                    Image(systemName: loadingError ? "exclamationmark.circle.fill" : "plus.circle.fill")
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(loadingError ? AnyShapeStyle(.red) : AnyShapeStyle(.tint))
                }
            }
            .contentShape(.rect)
        }
        #if !os(tvOS)
        .buttonStyle(.plain)
        #endif
        .disabled(loading)
        .accessibilityHint("Add Community")
    }

    private func addCommunity() {
        loadingError = false
        loading = true
        Task {
            do {
                try await context.addCommunity(at: recommendCommunity.host)
            } catch {
                loadingError = true
            }
            loading = false
        }
    }
}

#Preview {
    List([RecommendCommunity].recommended) {
        RecommendCommunityLabel(recommendCommunity: $0)
    }
    .modelContainer(previewContainer)
}
