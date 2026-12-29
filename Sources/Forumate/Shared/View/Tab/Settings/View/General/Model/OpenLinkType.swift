//
//  OpenLinkType.swift
//  Forumate
//
//  Created by Kyle on 2023/6/4.
//

import Foundation
import SwiftUI

#if os(iOS) || os(visionOS)
enum OpenLinkType: String, Hashable, CaseIterable {
    case modal = "In-App Safari"
    case safari = "Safari App"

    var title: LocalizedStringKey {
        switch self {
        case .modal: "In Forumate"
        case .safari: "Outside Forumate"
        }
    }
}

extension OpenLinkType: Unspecifiable {
    static var unspecified: OpenLinkType { modal }
}

enum OpenLinkTypeSetting: Setting {
    typealias Value = OpenLinkType
    static var key: String { "open_link_type" }
}

#endif
