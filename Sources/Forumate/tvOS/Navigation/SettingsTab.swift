//
//  SettingsTab.swift
//  ForumateTV
//
//  Created by Kyle on 2023/11/22.
//

import SwiftUI

struct SettingsTab: View {
    @State private var destination: SettingsTabDestination?

    var body: some View {
        NavigationStack {
            SettingsTabRoot(selection: $destination)
                .navigationDestination(item: $destination) { destination in
                    SettingsDetail(destination: destination)
                }
        }
    }
}

#Preview {
    SettingsTab()
        .environment(PlusManager())
        .environment(ThemeManager())
}
