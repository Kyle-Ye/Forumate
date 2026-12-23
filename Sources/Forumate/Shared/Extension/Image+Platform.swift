//
//  Image+Platform.swift
//  Forumate
//
//  Created by Kyle on 2023/9/1.
//

import OpenSwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Image {
    init(platformNamed name: String) {
        #if os(macOS)
        self.init(nsImage: NSImage(named: name) ?? NSImage())
        #else
        self.init(uiImage: UIImage(named: name) ?? UIImage())
        #endif
    }
}
