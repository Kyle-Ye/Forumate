//
//  Text+Date.swift
//  Forumate
//
//  Created by Kyle on 2023/9/11.
//

import SwiftUI

extension Date {
    var formattedText: Text {
        if Calendar.current.isDateInToday(self) {
            Text(self, format: .relative(presentation: .named))
        } else {
            Text(self, format: .dateTime.year().month().day())
        }
    }
}
