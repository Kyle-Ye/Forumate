//
//  SettingsTabDestination.swift
//  Forumate
//
//  Created by Kyle on 2023/6/10.
//

import SwiftUI

enum SettingsTabDestination: Hashable {
    case forumatePlus
    #if os(iOS) || os(tvOS)
    case iconSelector
    #endif
    #if os(iOS)
    case theme
    #endif
    case general
    #if DEBUG
    case notification
    #endif
    case support
    case privacy
    case acknowledgement

    var title: LocalizedStringKey {
        switch self {
        case .forumatePlus: "Forumate+"
        #if os(iOS) || os(tvOS)
        case .iconSelector: "App Icon"
        #endif
        #if os(iOS)
        case .theme: "Theme"
        #endif
        case .general: "General"
        #if DEBUG
        case .notification: "Notifications"
        #endif
        case .support: "Support"
        case .privacy: "Privacy Policy"
        case .acknowledgement: "Acknowledgements"
        }
    }
}

/// The page shown for a destination.
struct SettingsDetail: View {
    let destination: SettingsTabDestination

    var body: some View {
        Group {
            switch destination {
            case .forumatePlus: ForumatePlusSection()
            #if os(iOS) || os(tvOS)
            case .iconSelector: IconSelectorSection()
            #endif
            #if os(iOS)
            case .theme: ThemeSection()
            #endif
            case .general: GeneralSection()
            #if DEBUG
            case .notification: ContentUnavailableView("Unimplemented Feature", systemImage: "hammer")
            #endif
            case .support: SupportSection()
            case .privacy: PrivacyPolicySection()
            case .acknowledgement: AcknowSection()
            }
        }
        .navigationTitle(destination.title)
        #if os(iOS) || os(visionOS) || os(watchOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
