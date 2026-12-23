//
//  ForumateApp.swift
//  Forumate
//
//  Created by Kyle on 2023/4/19.
//

import SwiftUI

@main
struct ForumateApp: App {
    @State private var appState = AppState()
    @State private var plusManager = PlusManager()
    @State private var themeManager = ThemeManager()

    private var appModifier: AppViewModifier {
        AppViewModifier(appState: appState, plusManager: plusManager, themeManager: themeManager)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modifier(appModifier)
        }
        .commands {
            ToolbarCommands()
            SidebarCommands()
        }
        WindowGroup("Topic Detail", id: "topic", for: TopicRoute.self) { $route in
            TopicDetailWindow(route: route)
                .modifier(appModifier)
        }
    }
}
