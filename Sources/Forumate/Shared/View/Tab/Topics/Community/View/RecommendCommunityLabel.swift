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
    #if os(iOS)
    @State private var addition = CommunityAddition()

    var body: some View {
        let domain = recommendCommunity.host.host(percentEncoded: false)
        Button {
            addition.add(recommendCommunity.host, to: context)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    CommunityIdentity(title: recommendCommunity.title, domain: domain)
                    if addition.isAdding {
                        ProgressView()
                    } else {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                    }
                }
                if let error = addition.errorMessage {
                    CommunityErrorLabel(message: error)
                }
            }
            .contentShape(.rect)
        }
        .disabled(addition.isAdding)
        .accessibilityLabel { _ in
            Text("Add \(recommendCommunity.title)")
            if let domain { Text(domain) }
            if addition.isAdding { Text("Loading") }
            if let error = addition.errorMessage { Text(error) }
        }
        .onDisappear(perform: addition.cancel)
    }
    #else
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
    #endif
}

#Preview {
    List([RecommendCommunity].recommended) {
        RecommendCommunityLabel(recommendCommunity: $0)
    }
    .modelContainer(previewContainer)
}
