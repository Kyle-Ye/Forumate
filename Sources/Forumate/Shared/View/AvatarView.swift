//
//  AvatarView.swift
//  Forumate
//
//  Created by Kyle on 2026/12/23.
//

import SwiftUI

struct AvatarView: View {
    private let url: URL?
    @ScaledMetric private var size: Double

    init(url: URL?, size: Double) {
        self.url = url
        _size = ScaledMetric(wrappedValue: size)
    }

    var body: some View {
        AsyncImage(url: url) { image in
            image
                .resizable()
                .scaledToFit()
        } placeholder: {
            Rectangle()
                .fill(.quaternary)
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
    }
}
