//
//  PickerStyleType.swift
//  Forumate
//
//  Created by Kyle on 2023/6/4.
//

import Foundation
import SwiftUI

enum PickerStyleType: String, Hashable, CaseIterable {
    case automatic = "Automatic"
    #if os(iOS) || os(visionOS) || os(watchOS) || os(tvOS)
    case navigationLink = "Navigation Link"
    #endif
    #if os(iOS) || os(visionOS) || os(macOS)
    case menu = "Menu"
    case palette = "Palette"
    #endif

    var title: LocalizedStringKey {
        switch self {
        case .automatic: "Automatic"
        #if os(iOS) || os(visionOS) || os(watchOS) || os(tvOS)
        case .navigationLink: "Separate Page"
        #endif
        #if os(iOS) || os(visionOS) || os(macOS)
        case .menu: "Menu"
        case .palette: "Horizontal Row"
        #endif
        }
    }

    func displayTitle(for style: PickerStyleType) -> LocalizedStringKey {
        #if os(iOS) || os(visionOS) || os(macOS)
        if style == .palette {
            #if os(iOS) || os(visionOS)
            if self == .navigationLink { return "Page" }
            #endif
            if self == .palette { return "Row" }
        }
        #endif
        return title
    }
}

extension PickerStyleType: Unspecifiable {
    static var unspecified: PickerStyleType { automatic }
}

enum PickerStyleTypeSetting: Setting {
    typealias Value = PickerStyleType
    static var key: String { "picker_style_type" }
}

extension View {
    @ViewBuilder
    func pickerStyleType(_ type: PickerStyleType) -> some View {
        switch type {
        case .automatic: pickerStyle(.automatic)
        #if os(iOS) || os(visionOS) || os(watchOS) || os(tvOS)
        case .navigationLink: pickerStyle(.navigationLink) // FIXME: Known dark text issue on iPadOS 16
        #endif
        #if os(iOS) || os(visionOS) || os(macOS)
        case .menu: pickerStyle(.menu)
        #endif
        #if os(iOS) || os(visionOS) || os(macOS)
        case .palette: pickerStyle(.palette)
        #endif
        }
    }
}
