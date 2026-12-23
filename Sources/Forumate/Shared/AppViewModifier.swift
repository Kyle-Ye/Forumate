//
//  AppViewModifier.swift
//  Forumate
//
//  Created by Kyle on 2023/9/9.
//

import SwiftData
import SwiftUI

/// Injects the shared app state and theme into the root view of a scene.
struct AppViewModifier: ViewModifier {
    let appState: AppState
    let plusManager: PlusManager
    let themeManager: ThemeManager

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .environment(appState)
            .environment(plusManager)
            .environment(themeManager)
            .modelContainer(.forumate)
            .asyncImageURLSession(.images)
        #if os(iOS) || os(macOS)
            .tint(themeManager.accentColor(for: colorScheme))
            .preferredColorScheme(themeManager.colorScheme)
        #endif
    }
}

extension ModelContainer {
    static let forumate: ModelContainer = {
        do {
            return try ModelContainer(for: Community.self, Account.self)
        } catch {
            fatalError("Failed to create app container: \(error)")
        }
    }()
}

extension URLSession {
    /// Icons and avatars never change at the same URL, so prefer the cache over revalidation.
    fileprivate static let images: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        configuration.urlCache = URLCache(memoryCapacity: 32 << 20, diskCapacity: 128 << 20)
        return URLSession(configuration: configuration)
    }()
}
