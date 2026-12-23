//
//  PostActionCodeView.swift
//  Forumate
//
//  Created by Kyle on 2023/9/11.
//

import DiscourseKit
import HtmlText
import SwiftUI

struct PostActionCodeView: View {
    @Environment(CommunityDetailState.self) private var state
    let post: Post

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                if let iconName {
                    Image(systemName: iconName)
                        .imageScale(.large)
                }
                AvatarView(url: state.avatarURL(for: post), size: 20)
                text
                    .textCase(.uppercase)
                    .bold()
            }
            .foregroundStyle(.secondary)
            if !post.cooked.isEmpty {
                HtmlText(post.cooked, baseURL: state.community.host)
            }
        }
    }

    private var iconName: String? {
        if post.isPinned {
            "pin.fill"
        } else if post.isClosed {
            "lock.fill"
        } else if post.isSplit {
            "arrow.triangle.branch"
        } else {
            nil
        }
    }

    private var text: Text {
        if post.isPinned {
            Text("Pinned \(post.createdAt.formattedText)")
        } else if post.isClosed {
            Text("Closed \(post.createdAt.formattedText)")
        } else if post.isSplit {
            Text("Split this topic \(post.createdAt.formattedText)")
        } else {
            post.createdAt.formattedText
        }
    }
}

#Preview {
    let pinnedData = #"""
    {
        "id": 1,
        "name": "Test1",
        "username": "Test2",
        "action_code": "pinned.enabled",
        "avatar_template": "https://picsum.photos/200",
        "created_at": "2023-08-21T15:35:28.305Z",
        "cooked": "",
        "actions_summary": []
    }
    """#.data(using: .utf8)!
    let closedData = #"""
    {
        "id": 1,
        "name": "Test1",
        "username": "Test2",
        "action_code": "closed.enabled",
        "avatar_template": "https://picsum.photos/200",
        "created_at": "2023-08-21T15:35:28.305Z",
        "cooked": "",
        "actions_summary": []
    }
    """#.data(using: .utf8)!
    let splitData = #"""
    {
        "id": 1,
        "name": "Test1",
        "username": "Test2",
        "action_code": "split_topic",
        "avatar_template": "https://picsum.photos/200",
        "created_at": "2023-08-21T15:35:28.305Z",
        "cooked": "<p>A post was split to a new topic: <a href=\"/t/problem-with-if-and-else/30038\">Problem with if and else</a></p>",
        "actions_summary": []
    }
    """#.data(using: .utf8)!
    let pinnedPost = try! JSONDecoder.discourse.decode(Post.self, from: pinnedData)
    let closedPost = try! JSONDecoder.discourse.decode(Post.self, from: closedData)
    let splitPost = try! JSONDecoder.discourse.decode(Post.self, from: splitData)

    return ScrollView {
        PostActionCodeView(post: pinnedPost)
        Divider()
        PostActionCodeView(post: closedPost)
        Divider()
        PostActionCodeView(post: splitPost)
    }
    .environment(CommunityDetailState(community: .swift))
}
