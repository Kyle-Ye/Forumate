//
//  PostActionCodeView.swift
//  Forumate
//
//  Created by Kyle on 2023/9/11.
//

import DiscourseKit
import Foundation
import HtmlText
import OpenSwiftUI

struct PostActionCodeView: View {
    let post: Post
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Image(systemName: iconName).imageScale(.large)
                AsyncImage(url: state.avatarURL(for: post)) { image in
                    image.resizable()
                        .aspectRatio(contentMode: .fit)
                } placeholder: {
                    Color.gray
                }
                .clipShape(Circle())
                .frame(width: smallAvatarSize, height: smallAvatarSize)
                .padding(.horizontal, padding)
                text.textCase(.uppercase)
                    .bold()
                Spacer()
            }
            .foregroundStyle(.gray)
            // FIXME: The link may be relative to the community host. (eg. "/t/30038")
            AttributedText(rawHtml: post.cooked)
        }
    }
    
    @EnvironmentObject private var state: CommunityDetailState

    @ScaledMetric
    private var smallAvatarSize = 20

    private var padding: Double { 2 }
    
    private var iconName: String {
        if post.isPinned {
            "pin.fill"
        } else if post.isClosed {
            "lock.fill"
        } else if post.isSplit {
            "arrow.triangle.branch"
        } else {
            ""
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
            Text("\(post.createdAt.formattedText)")
        }
    }
}

#if DEBUG
private struct PostActionCodePreviewHelper: View {
    let posts: [Post]
    var body: some View {
        ScrollView {
            VStack {
                ForEach(posts, id: \.id) { post in
                    PostActionCodeView(post: post)
                    Divider()
                }
            }
        }
        .environmentObject(CommunityDetailState(community: .swift))
        #if os(iOS) || os(macOS)
            .environment(ThemeManager())
        #endif
    }
}
#endif
