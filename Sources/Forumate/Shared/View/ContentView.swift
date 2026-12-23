//
//  ContentView.swift
//  Forumate
//
//  Created by Kyle on 2026/12/23.
//

import SwiftUI

struct ContentView: View {
    @AppStorage("starter_intro_version") private var starterIntroVersion = 0
    @State private var showStarterIntro = false
    #if os(iOS) || os(visionOS)
    @AppStorage(OpenLinkTypeSetting.self) private var openLinkType
    #endif

    var body: some View {
        root
            .onAppear {
                showStarterIntro = starterIntroVersion < AppInfo.starterIntroVersion
            }
            .sheet(isPresented: $showStarterIntro) {
                starterIntroVersion = AppInfo.starterIntroVersion
            } content: {
                StarterIntro()
            }
        #if os(iOS) || os(visionOS)
            .environment(\.openURL, OpenURLAction { url in
                .systemAction(prefersInApp: openLinkType == .modal && url.scheme?.hasPrefix("http") == true)
            })
        #endif
    }

    private var root: some View {
        #if os(macOS)
        TopicsTab()
        #else
        TabView {
            Tab("Topics", systemImage: "doc.text.image") {
                TopicsTab()
            }
            #if DEBUG
            Tab("Inbox", systemImage: "tray") {
                InboxTab()
            }
            #endif
            Tab("Settings", systemImage: "gearshape") {
                SettingsTab()
            }
        }
        #if os(iOS)
        .tabBarMinimizeBehavior(.onScrollDown)
        #elseif os(watchOS)
        .tabViewStyle(.verticalPage(transitionStyle: .identity))
        #endif
        #endif
    }
}

#Preview {
    ContentView()
        .modifier(AppViewModifier(appState: AppState(), plusManager: PlusManager(), themeManager: ThemeManager()))
}
