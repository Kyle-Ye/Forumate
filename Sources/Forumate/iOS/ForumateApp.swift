//
//  ForumateApp.swift
//  Forumate
//
//  Created by Kyle on 2023/4/19.
//

import DiscourseKit
import OpenObservation
import OpenSwiftUI

@main
struct ForumateApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    @StateObject private var appState = AppState()
    @State private var communityStore = CommunityStore()
    @State private var themeManager = ThemeManager()
    @State private var plusManager = PlusManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modifier(AppViewModifier())
                .environmentObject(appState)
                .environment(communityStore)
                .environment(plusManager)
                .environment(themeManager)
        }
    }
}
