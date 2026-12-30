//
//  CategoryLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct CategoryLabel: View {
    let category: Category

    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var childCount = 0
    var isSubcategory = false

    private var secondary: Color { reduceTransparency ? .primary : .readingSecondary }
    private var stacked: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        HStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: category.color) ?? secondary)
                    .frame(width: 13, height: 13)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(category.name)
                        .font(isSubcategory ? .body : .headline)
                    if !isSubcategory, let description = category.descriptionText, !description.isEmpty {
                        Text(description.unescapingHTMLEntities)
                            .font(.subheadline)
                            .foregroundStyle(secondary)
                            .lineLimit(stacked ? nil : 2)
                    }
                    if stacked { count }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !stacked { count }
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.medium))
                .foregroundStyle(secondary)
                .accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, isSubcategory ? 6 : 15)
        .frame(minHeight: 48)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var count: some View {
        if childCount > 0 {
            ViewThatFits(in: .horizontal) {
                Text("\(childCount) Subcategories")
                Text(childCount, format: .number)
                    .fixedSize()
                    .accessibilityLabel("\(childCount) Subcategories")
            }
            .font(.footnote)
            .foregroundStyle(secondary)
        }
    }
    #else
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
    #endif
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
