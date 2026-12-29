//
//  PostView.swift
//  Forumate
//
//  Created by Kyle on 2023/6/3.
//

import DiscourseKit
import HtmlText
import SwiftUI

struct PostView: View {
    @Environment(CommunityDetailState.self) private var state
    #if os(iOS) || os(macOS)
    @Environment(ThemeManager.self) private var themeManager
    #endif
    let post: Post

    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17
    @ScaledMetric(relativeTo: .title2) private var mainHeadingSize: CGFloat = 22
    @ScaledMetric(relativeTo: .title3) private var headingSize: CGFloat = 20
    var replyCount: Int? = nil
    var jumpToReplies: (() -> Void)? = nil

    private var secondary: Color { reduceTransparency ? .primary : .readingSecondary }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let replyCount {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        author
                        replySummary(replyCount)
                    }
                } else {
                    HStack(spacing: 12) {
                        author.frame(maxWidth: .infinity, alignment: .leading)
                        replySummary(replyCount).layoutPriority(1)
                    }
                }
            } else {
                author
            }
            if !post.cooked.isEmpty {
                HtmlText(post.cooked, css: css + readingCSS, baseURL: state.community.host)
            }
            if post.likeCount > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "heart")
                    Text(post.likeCount, format: .number)
                }
                .font(.subheadline)
                .foregroundStyle(secondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(post.likeCount) Likes")
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // Avoid showing “Some_User Some User” as two names for the same person.
    private var distinctDisplayName: String? {
        guard let name = post.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
        func compact(_ value: String) -> String {
            value.lowercased().filter { $0.isLetter || $0.isNumber }
        }
        return compact(name) == compact(post.username) ? nil : name
    }

    private var author: some View {
        HStack(spacing: 10) {
            AvatarView(url: state.avatarURL(for: post), size: 36, name: post.username)
            VStack(alignment: .leading, spacing: 0) {
                let username = Text(post.username).fontWeight(.semibold)
                if let name = distinctDisplayName {
                    Text("\(username) \(Text(name).foregroundStyle(secondary))")
                } else {
                    username
                }
                Text(post.createdAt, format: .dateTime.year().month().day())
                    .font(.footnote)
                    .foregroundStyle(secondary)
            }
            .font(.callout)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func replySummary(_ count: Int) -> some View {
        let summary = HStack(spacing: 4) {
            Image(systemName: "bubble.left").accessibilityHidden(true)
            Text("\(count) Replies")
        }
        .font(.subheadline.weight(.medium))
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())

        if count > 0, let jumpToReplies {
            Button(action: jumpToReplies) { summary }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .accessibilityLabel("Jump to \(count) Replies")
        } else {
            summary.foregroundStyle(secondary)
        }
    }

    // Keep the shared Discourse styles for quotes, media, emoji and themed links.
    private var readingCSS: String {
        """
        body {
            margin: 0;
            font-size: \(bodySize)px;
            line-height: 1.412;
            overflow-wrap: anywhere;
            -webkit-hyphens: manual;
        }
        body > * { margin-block: 0; }
        body > * + * { margin-block-start: 14px; }
        body > * + :is(h1, h2, h3, h4) { margin-block-start: 23px; }
        body > :is(h1, h2, h3, h4) + * { margin-block-start: 8px; }
        h1, h2 { font-weight: 600; line-height: 1.25; }
        h1 { font-size: \(mainHeadingSize)px; }
        h2 { font-size: \(headingSize)px; }
        :is(h1, h2) :is(strong, b) { font-weight: inherit; }
        a:any-link { text-decoration: underline; text-underline-offset: 0.12em; }
        ul, ol { padding-inline-start: 1.4em; }
        pre, table {
            max-width: 100%;
            overflow-x: auto;
        }
        table { display: block; }
        pre { white-space: pre; overflow-wrap: normal; }
        pre code {
            overflow: visible;
            box-sizing: border-box;
            min-width: 100%;
            width: max-content;
        }
        """
    }
    #else
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                AvatarView(url: state.avatarURL(for: post), size: 36)
                VStack(alignment: .leading) {
                    HStack {
                        Text(post.username)
                            .bold()
                        if let name = post.name, !name.isEmpty {
                            Text(name)
                                .foregroundStyle(.secondary)
                        }
                    }
                    post.createdAt.formattedText
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
            }
            // TODO: Add forum specific css injection
            HtmlText(post.cooked, css: css, baseURL: state.community.host)
            if post.likeCount > 0 {
                Text("\(Image(systemName: "heart")) \(post.likeCount)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("\(post.likeCount) Likes")
            }
        }
    }
    #endif

    private var css: String {
        let css = Self.defaultCSS + ":root { --content-margin: 0px; } body { background-color: transparent; }"
        #if os(iOS) || os(macOS)
        return css + """
        :root {
            --link-color: #\(themeManager.lightColor.hexRGBA);
            --header-link-color: #\(themeManager.lightColor.hexRGBA);
        }
        @media(prefers-color-scheme: dark) {
            :root {
                --link-color: #\(themeManager.darkColor.hexRGBA);
                --header-link-color: #\(themeManager.darkColor.hexRGBA);
            }
        }
        """
        #else
        return css
        #endif
    }

    private static let defaultCSS = Bundle.main.url(forResource: "styleSheet", withExtension: "css")
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
}

#if DEBUG
#Preview {
    let data = Data(#"""
    {
        "id": 1,
        "name": "Test1",
        "username": "Test2",
        "avatar_template": "https://picsum.photos/200",
        "created_at": "2023-08-21T15:35:28.305Z",
        "cooked": "<aside class=\"quote no-group\"><div class=\"title\">Demo:</div><blockquote><p>A quoted reply with <code>CodeExample</code> and an <a href=\"https://example.com\">Example Link</a></p></blockquote></aside><p>A reply long enough to wrap onto a second line on most of the supported platforms.</p><pre><code class=\"lang-swift\">protocol S {\n  func decode(_ encoded: some Collection&lt;UInt8&gt;) -&gt; any Collection&lt;UInt8&gt;\n}\n</code></pre>",
        "actions_summary": []
    }
    """#.utf8)
    ScrollView {
        PostView(post: try! JSONDecoder.discourse.decode(Post.self, from: data))
    }
    .environment(CommunityDetailState(community: .swift))
    .environment(ThemeManager())
}
#endif
