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
            }
        }
    }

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
