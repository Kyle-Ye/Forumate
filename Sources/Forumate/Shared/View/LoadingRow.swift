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

    var body: some View {
        Group {
            if failed {
                ContentUnavailableView {
                    Label("Failed to Load", systemImage: "wifi.exclamationmark")
                } actions: {
                    Button("Retry") {
                        Task { await retry() }
                    }
                }
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
}

#Preview {
    List {
        LoadingRow(failed: false) {}
        LoadingRow(failed: true) {}
    }
}
