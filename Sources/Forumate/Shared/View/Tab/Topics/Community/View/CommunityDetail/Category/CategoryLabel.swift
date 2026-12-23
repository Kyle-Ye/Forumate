//
//  CategoryLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct CategoryLabel: View {
    let category: Category

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            CategoryText(category: category)
                .font(.headline)
                .lineLimit(1)
            if let description = category.descriptionText, !description.isEmpty {
                Text(description.unescapingHTMLEntities)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }
}

extension String {
    /// Discourse strips the tags from plain text descriptions, but keeps the escaped characters.
    var unescapingHTMLEntities: String {
        [("&quot;", "\""), ("&#39;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&nbsp;", " "), ("&hellip;", "…"), ("&amp;", "&")]
            .reduce(self) { $0.replacing($1.0, with: $1.1) }
    }
}

#Preview {
    List {
        CategoryLabel(category: .announcements)
        CategoryLabel(category: .evolution)
    }
}
