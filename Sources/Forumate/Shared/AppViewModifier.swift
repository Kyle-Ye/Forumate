//
//  AppViewModifier.swift
//  Forumate
//
//  Created by Kyle on 2023/9/9.
//

import OpenSwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct AppViewModifier: ViewModifier {
    #if os(iOS) || os(macOS)
    @Environment(ThemeManager.self)
    private var themeManager
    #endif

    func body(content: Content) -> some View {
        let base = content
            .modifier(OSModalHostModifier())
        #if os(iOS) || os(macOS)
        Group {
            if let scheme = themeManager.colorScheme {
                base
                    .preferredColorScheme(scheme)
                    .environment(\.colorScheme, scheme)
            } else {
                base
                    .preferredColorScheme(nil)
            }
        }
        .tint(themeManager.accentColor)
        .onAppear {
            applyWindowStyle(themeManager.colorScheme)
        }
        .onChange(of: themeManager.colorScheme) { _, newScheme in
            applyWindowStyle(newScheme)
        }
        #else
        base
        #endif
    }

    private func applyWindowStyle(_ scheme: ColorScheme?) {
        #if canImport(UIKit)
        let style: UIUserInterfaceStyle
        switch scheme {
        case .light: style = .light
        case .dark: style = .dark
        case nil: style = .unspecified
        @unknown default: style = .unspecified
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
        #endif
    }
}
