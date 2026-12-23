//
//  StarterIntroCard.swift
//  Forumate
//
//  Created by Kyle on 2023/6/7.
//

import Foundation
import OpenSwiftUI

struct StarterIntroCard<S: ShapeStyle> {
    let image: String
    let text: LocalizedStringKey
    let style: S
}
