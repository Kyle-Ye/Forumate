//
//  LoadingRow.swift
//  Forumate
//
//  Created by Kyle on 2026/12/23.
//

import SwiftUI

/// Shown in place of remote content that is loading or failed to load.
struct LoadingRow: View {
    let failed: Bool
    let retry: () async -> Void
    var label: LocalizedStringKey = "Loading"

    var body: some View {
        Group {
            if failed {
                ContentUnavailableView {
                    Label("Failed to Load", systemImage: "arrow.clockwise")
                } actions: {
                    Button {
                        Task { await retry() }
                    } label: {
                        Text("Retry")
                            #if os(iOS)
                            .frame(minWidth: 64, minHeight: 44)
                            .contentShape(.rect)
                            #endif
                    }
                }
            } else {
                ProgressView().accessibilityLabel(Text(label))
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
}

/// Retry a refresh without hiding already downloaded content.
struct RefreshErrorRow: View {
    let retry: () async -> Void

    var body: some View {
        Button {
            Task { await retry() }
        } label: {
            Label("Refresh Failed. Retry", systemImage: "arrow.clockwise")
                .font(.subheadline)
                .frame(minHeight: 44)
        }
    }
}

#Preview {
    List {
        LoadingRow(failed: false) {}
        LoadingRow(failed: true) {}
    }
}
