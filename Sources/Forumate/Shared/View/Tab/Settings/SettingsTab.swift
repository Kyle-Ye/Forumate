//
//  SettingsTab.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct SettingsTab: View {
    @AppStorage(SplitViewStyleTypeSetting.self) private var splitViewStyle
    @State private var destination: SettingsTabDestination?

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            SettingsTabRoot(selection: $destination)
                .toolbar(removing: .sidebarToggle)
        } detail: {
            NavigationStack {
                if let destination {
                    SettingsDetail(destination: destination)
                } else {
                    ContentUnavailableView("No Setting Selected", systemImage: "gearshape")
                }
            }
            .id(destination)
        }
        .navigationSplitViewStyleType(splitViewStyle)
    }
}

#Preview {
    SettingsTab()
        .environment(PlusManager())
        .environment(ThemeManager())
}
