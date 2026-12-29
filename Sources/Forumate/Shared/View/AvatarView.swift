//
//  AvatarView.swift
//  Forumate
//
//  Created by Kyle on 2026/12/23.
//

import SwiftUI

struct AvatarView: View {
    private let url: URL?
    private let initial: String?
    @ScaledMetric private var size: Double

    init(url: URL?, size: Double, name: String? = nil) {
        initial = name?.first.map { String($0).uppercased() }
        self.url = url
        _size = ScaledMetric(wrappedValue: size)
    }

    var body: some View {
        AsyncImage(url: url) { image in
            image
                .resizable()
                .scaledToFit()
        } placeholder: {
            if let initial {
                Text(verbatim: initial)
                    .font(.system(size: size * 0.48, weight: .medium))
                    .foregroundStyle(.background)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.primary)
            } else {
                Rectangle().fill(.quaternary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
    }
}
