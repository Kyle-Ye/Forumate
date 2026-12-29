//
//  ThemeManager.swift
//  Forumate
//
//  Created by Kyle on 2023/9/5.
//

import SwiftUI

@MainActor
@Observable
final class ThemeManager {
    enum AppearanceState: Int, CaseIterable {
        case automatic, light, dark
    }

    private enum Key {
        static let appearanceState = "appearance_state"
        static let lightColor = "appearance_light_color"
        static let darkColor = "appearance_dark_color"
        static let enableCustomColor = "appearance_enable_custom_color"
    }

    @ObservationIgnored
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearanceState = AppearanceState(rawValue: defaults.integer(forKey: Key.appearanceState)) ?? .automatic
        enableCustomColor = defaults.bool(forKey: Key.enableCustomColor)
        lightColorHex = defaults.string(forKey: Key.lightColor)
        darkColorHex = defaults.string(forKey: Key.darkColor)
    }

    var appearanceState: AppearanceState {
        didSet { defaults.set(appearanceState.rawValue, forKey: Key.appearanceState) }
    }

    var enableCustomColor: Bool {
        didSet {
            defaults.set(enableCustomColor, forKey: Key.enableCustomColor)
            if !enableCustomColor {
                lightColorHex = nil
                darkColorHex = nil
            }
        }
    }

    private var lightColorHex: String? {
        didSet { defaults.set(lightColorHex, forKey: Key.lightColor) }
    }

    private var darkColorHex: String? {
        didSet { defaults.set(darkColorHex, forKey: Key.darkColor) }
    }

    var lightColor: Color {
        get { lightColorHex.flatMap { Color(hex: $0) } ?? Self.defaultAccentColor(for: .light) }
        set { lightColorHex = newValue.hexRGBA }
    }

    var darkColor: Color {
        get { darkColorHex.flatMap { Color(hex: $0) } ?? Self.defaultAccentColor(for: .dark) }
        set { darkColorHex = newValue.hexRGBA }
    }

    var colorScheme: ColorScheme? {
        switch appearanceState {
        case .automatic: nil
        case .light: .light
        case .dark: .dark
        }
    }

    func accentColor(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? darkColor : lightColor
    }

    private static func defaultAccentColor(for colorScheme: ColorScheme) -> Color {
        #if os(iOS)
        return Color(rgb: colorScheme == .dark ? 0xFF5179 : 0x0067D8)
        #else
        var environment = EnvironmentValues()
        environment.colorScheme = colorScheme
        return Color(Color.accent.resolve(in: environment))
        #endif
    }
}
