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

    private var originalPoster: User? {
        if let creator = topic.details?.createdBy { return creator }
        if let poster = topic.op ?? topic.posters.first(where: { $0.extras?.contains("original") == true }) {
            return state.user(for: poster.userID)
        }
        // Discourse lists the OP first, but localizes the poster descriptions.
        guard let first = topic.posters.first, !first.isFP, !first.isMRP else { return nil }
        return state.user(for: first.userID)
    }

    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .footnote) private var countSize: CGFloat = 14

    private var pinned: Bool { topic.pinned || topic.pinnedGlobally }

    var body: some View {
        let category = state.category(for: topic.categoryID).flatMap { $0.name.isEmpty ? nil : $0 }
        let author = originalPoster.flatMap { $0.username.isEmpty ? nil : $0.username }
        let replies = state.displayReplyCount(for: topic)
        let header = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))

        VStack(alignment: .leading, spacing: 6) {
            header {
                Text(topic.title)
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                    .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
                if let replies {
                    HStack(spacing: 4) {
                        Image(systemName: "bubble.left")
                            .font(.subheadline)
                        Text(replies, format: .number)
                            .font(.system(size: countSize))
                            .monospacedDigit()
                    }
                    .frame(minWidth: 35, alignment: .trailing)
                    .layoutPriority(1)
                }
            }
            metadata(category: showCategory ? category : nil, author: author)
                .frame(minHeight: 18)
            TopicTagsText(tags: topic.tags)
        }
        .font(.footnote)
        .foregroundStyle(reduceTransparency ? Color.primary : Color.readingSecondary)
        .multilineTextAlignment(.leading)
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel { _ in
            Text(topic.title)
            if pinned { Text("Pinned") }
            if topic.closed { Text("Locked") }
            if let category { Text("Category: \(category.name)") }
            if let author { Text("Author: \(author)") }
            if let replies { Text("\(replies) Replies") }
            Text("Last activity: \(topic.lastPostedAt, format: .dateTime.year().month(.wide).day().hour().minute())")
        }
    }

    private func metadata(category: Category?, author: String?) -> some View {
        let activity = Text(.currentDate, format: Date.AnchoredRelativeFormatStyle(
            anchor: topic.lastPostedAt,
            allowedFields: [.year, .month, .week, .day, .hour, .minute],
            unitsStyle: .abbreviated
        ))
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                categoryLabel(category)
                if category != nil && author != nil { Text(verbatim: "·") }
                authorLabel(author)
                Spacer(minLength: 0)
                activity
            }
            VStack(alignment: .leading, spacing: 6) {
                categoryLabel(category)
                authorLabel(author)
                activity
            }
        }
    }

    @ViewBuilder
    private func categoryLabel(_ category: Category?) -> some View {
        if let category {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: category.color) ?? Color.readingSecondary)
                    .frame(width: 9, height: 9)
                Text(category.name)
            }
        }
    }

    @ViewBuilder
    private func authorLabel(_ author: String?) -> some View {
        if author != nil || pinned || topic.closed {
            HStack(spacing: 6) {
                if let author { Text(author) }
                if pinned { Image(systemName: "pin.fill").font(.caption) }
                if topic.closed { Image(systemName: "lock.fill").font(.caption) }
            }
        }
    }
    #else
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
            if let user = originalPoster {
                HStack(spacing: 6) {
                    AvatarView(url: state.avatarURL(for: user), size: 18)
                    Text(user.username)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            HStack(spacing: 8) {
                if let replies = topic.displayReplyCount {
                    Text("\(Image(systemName: "message")) \(replies)")
                        .accessibilityLabel("\(replies) Replies")
                }
                Text("\(Image(systemName: "clock")) \(topic.lastPostedAt.formattedText) · \(topic.lastPosterUsername)")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
    }
    #endif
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
    #if os(iOS)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    #endif

    var body: some View {
        if !tags.isEmpty {
            #if os(iOS)
            let opaque = reduceTransparency || contrast == .increased
            TopicTagLayout {
                // Legacy Discourse responses have tag names but no numeric IDs.
                ForEach(tags, id: \.name) { tag in
                    Text(tag.name)
                        .font(.caption)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 17)
                        .foregroundStyle(opaque ? Color.primary : Color.readingTag)
                        .padding(.vertical, 2)
                        .padding(.horizontal, 6)
                        .background(
                            Color(uiColor: opaque ? .secondarySystemBackground : .quaternarySystemFill),
                            in: .rect(cornerRadius: 5)
                        )
                }
            }
            #else
            Text(tags.map { "#\($0.name)" }.joined(separator: "  "))
                .font(.caption)
                .foregroundStyle(.tint)
            #endif
        }
    }
}

#if os(iOS)
private struct TopicTagLayout: Layout {
    private let spacing: CGFloat = 5

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        _ = arrange(subviews, width: bounds.width, origin: bounds.origin)
    }

    private func arrange(_ subviews: Subviews, width: CGFloat?, origin: CGPoint? = nil) -> CGSize {
        var size = CGSize.zero
        var cursor = CGPoint.zero
        for subview in subviews {
            // Propose a full line so an individual oversized tag can wrap internally.
            let item = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if let width, cursor.x > 0, cursor.x + item.width > width {
                cursor = CGPoint(x: 0, y: size.height + spacing)
            }
            if let origin {
                subview.place(at: CGPoint(x: origin.x + cursor.x, y: origin.y + cursor.y), proposal: ProposedViewSize(item))
            }
            size.width = max(size.width, cursor.x + item.width)
            size.height = max(size.height, cursor.y + item.height)
            cursor.x += item.width + spacing
        }
        return size
    }
}
#endif

#Preview {
    List {
        TopicLabel(topic: .test)
    }
    .environment(CommunityDetailState(community: .swift))
}
