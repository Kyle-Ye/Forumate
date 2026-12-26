//
//  CommunityLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftUI

struct CommunityLabel: View {
    let community: Community

    #if os(iOS)
    var body: some View {
        CommunityIdentity(title: community.title, icon: icon)
    }

    private var icon: URL? {
        guard let icon = community.icon else { return nil }
        return URL(string: icon.relativeString, relativeTo: community.host)?.absoluteURL
    }
    #else
    @ScaledMetric(relativeTo: .body) private var iconSize = 28

    var body: some View {
        Label {
            Text(community.title)
                .fontDesign(.rounded)
                .lineLimit(1)
        } icon: {
            AsyncImage(url: community.icon) { image in
                image
                    .resizable()
                    .scaledToFit()
                    // Icons with a transparent background are designed for light surfaces.
                    .background(.white)
            } placeholder: {
                Text(community.title.prefix(1))
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.tint)
            }
            .frame(width: iconSize, height: iconSize)
            .clipShape(.rect(cornerRadius: iconSize / 4))
        }
    }
    #endif
}

#if os(iOS)
struct CommunityIdentity: View {
    let title: String
    var icon: URL?
    var domain: String?

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 28

    var body: some View {
        let size = min(iconSize, 44)
        HStack(spacing: 12) {
            AsyncImage(url: icon) { image in
                image.resizable().scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.white)
            } placeholder: {
                Text(title.prefix(1).uppercased())
                    .font(.system(size: size * 0.54, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(initialColor)
            }
            .frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size / 4))
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(Color.primary)
                    .frame(minHeight: 22)
                if let domain {
                    Text(domain)
                        .font(.footnote)
                        .foregroundStyle(reduceTransparency ? Color.primary : Color.readingSecondary)
                        .frame(minHeight: 18)
                }
            }
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
    }

    // A stable, dark swatch keeps the white initial legible without guessing a favicon URL.
    private var initialColor: Color {
        let hue = title.utf8.reduce(0) { ($0 * 31 + Int($1)) % 360 }
        return Color(hue: Double(hue) / 360, saturation: 0.7, brightness: 0.45)
    }
}
#endif

#Preview {
    List {
        CommunityLabel(community: .swift)
        CommunityLabel(community: Community(host: URL(string: "https://example.com")!, title: "Example"))
    }
}
