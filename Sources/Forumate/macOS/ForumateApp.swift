//
//  ForumateApp.swift
//  Forumate
//
//  Created by Kyle on 2023/4/19.
//

import os.log
import SwiftUI

@main
struct ForumateApp: App {
    @Environment(\.openWindow) private var openWindow
    @State private var appState = AppState()
    @State private var plusManager = PlusManager()
    @State private var themeManager = ThemeManager()

    @AppStorage(ShowMenuBarExtra.self)
    private var showMenuBarExtra

    private var appModifier: AppViewModifier {
        AppViewModifier(appState: appState, plusManager: plusManager, themeManager: themeManager)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modifier(appModifier)
        }
        .defaultSize(width: 1200, height: 800)
        .commands {
            ToolbarCommands()
            SidebarCommands()
            CommandGroup(after: .appSettings) {
                Button("Acknowledgements…") {
                    openWindow(id: "acknowledgements")
                }
            }
        }
        WindowGroup("Topic Detail", id: "topic", for: TopicRoute.self) { $route in
            TopicDetailWindow(route: route)
                .modifier(appModifier)
        }
        MenuBarExtra("Forumate Helper", systemImage: "f.square.fill", isInserted: $showMenuBarExtra) {
            ForumateHelpMenuBar()
        }
        Settings {
            SettingView()
                .modifier(appModifier)
        }
        Window("Acknowledgements", id: "acknowledgements") {
            AcknowledgementsWindowView()
                .modifier(appModifier)
        }
        .defaultSize(width: 400, height: 300)
        .commandsRemoved()
    }
}

struct ForumateHelpMenuBar: View {
    private static let logger = Logger(subsystem: Logger.subsystem, category: "ForumateHelpMenuBar")

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            guard let string = NSPasteboard.general.string(forType: .URL),
                  let url = URL(string: string) else {
                Self.logger.info("No valid URL in Pasterboard")
                return
            }
            // TODO: Unimplemented
            // 1. Get the communityID by url.host
            // 2. Get topic id info from url
            // 3. Update TopicDetailWindowModel to accept topic id
            // 4. Call openWindow with topic info and community info
            Self.logger.info("\(url.absoluteString) is detected. But this feature is not implemented")
        } label: {
            Text("Try to open Pasteboard URL in Forumate")
        }
    }
}
