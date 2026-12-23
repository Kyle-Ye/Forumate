//
//  CategoryText.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import OpenSwiftUI

struct CategoryText: View {
    let category: Category

    var body: some View {
        HStack(spacing: 6) {
            if let color = Color(hex: category.color) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(color)
                    .frame(width: 11, height: 11)
            }
            Text(category.name)
        }
    }
}

struct CategoryText_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            CategoryText(category: .announcements)
            CategoryText(category: .evolution)
        }
    }
}
