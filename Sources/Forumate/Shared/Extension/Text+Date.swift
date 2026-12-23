//
//  Text+Date.swift
//  Forumate
//
//  Created by Kyle on 2023/9/11.
//

import Foundation
import OpenSwiftUI

extension Date {
    var formattedText: Text {
        if Calendar.current.isDate(self, inSameDayAs: .now) {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .full
            return Text(verbatim: formatter.localizedString(for: self, relativeTo: .now))
        } else {
            return Text(verbatim: "on \(formatted(date: .long, time: .omitted))")
        }
    }
}

