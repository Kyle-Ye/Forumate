//
//  CategoryText.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct CategoryText: View {
    let category: Category

    var body: some View {
        let swatch = Text(Image(systemName: "square.fill"))
            .foregroundStyle(Color(hex: category.color) ?? .secondary)
        Text("\(swatch) \(category.name)")
            .accessibilityLabel(category.name)
    }
}

#Preview {
    VStack {
        CategoryText(category: .announcements)
        CategoryText(category: .evolution)
    }
}
