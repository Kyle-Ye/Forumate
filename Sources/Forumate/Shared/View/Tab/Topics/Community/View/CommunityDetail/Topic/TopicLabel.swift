//
//  TopicLabel.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import DiscourseKit
import SwiftUI

struct TopicLabel: View {
    @Environment(CommunityDetailState.self) private var state
    let topic: Topic
    var showCategory = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if showCategory, let category = state.category(for: topic.categoryID) {
                CategoryText(category: category)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            TopicTitleText(topic: topic)
                .font(.headline)
                .lineLimit(3)
            TopicTagsText(tags: topic.tags)
            if let op = topic.op, let user = state.user(for: op.userID) {
                HStack(spacing: 6) {
                    AvatarView(url: state.avatarURL(for: user), size: 18)
                    Text(user.username)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            HStack(spacing: 8) {
                Text("\(Image(systemName: "message")) \(topic.postsCount)")
                Text("\(Image(systemName: "clock")) \(topic.lastPostedAt.formattedText) · \(topic.lastPosterUsername)")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
    }
}

struct TopicTitleText: View {
    let topic: Topic

    var body: some View {
        let lock = topic.closed ? Text("\(Image(systemName: "lock.fill")) ") : Text(verbatim: "")
        let pin = topic.pinned || topic.pinnedGlobally ? Text("\(Image(systemName: "pin.fill")) ") : Text(verbatim: "")
        Text("\(lock)\(pin)\(topic.title)")
    }
}

struct TopicTagsText: View {
    let tags: [Tag]

    var body: some View {
        if !tags.isEmpty {
            Text(tags.map { "#\($0.name)" }.joined(separator: "  "))
                .font(.caption)
                .foregroundStyle(.tint)
        }
    }
}

#Preview {
    List {
        TopicLabel(topic: .test)
    }
    .environment(CommunityDetailState(community: .swift))
}
