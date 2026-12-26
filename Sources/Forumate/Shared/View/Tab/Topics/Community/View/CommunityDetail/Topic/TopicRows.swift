//
//  TopicRows.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import DiscourseKit
import SwiftUI

struct TopicRows: View {
    @Environment(TopicsTabState.self) private var tabState
    @Environment(CommunityDetailState.self) private var state
    let topics: [Topic]
    var showCategory = false

    var body: some View {
        ForEach(topics) { topic in
            let route = TopicRoute(communityID: state.community.id, topicID: topic.id)
            #if os(tvOS)
            Button { tabState.selectedTopic = route } label: {
                TopicLabel(topic: topic, showCategory: showCategory)
            }
            #else
            NavigationLink(value: route) {
                TopicLabel(topic: topic, showCategory: showCategory)
            }
            #if os(iOS)
            .navigationLinkIndicatorVisibility(.hidden)
            .readingListRow(divider: topic.id != topics.last?.id, bottom: 14)
            #endif
            #if os(iOS) || os(visionOS) || os(macOS)
            .modifier(TopicContextMenu(route: route))
            #endif
            #endif
        }
    }
}

#if os(iOS)
// A plain List adds a top rule and a full-point separator. Use only the
// bottom edge between rows, scaled to one physical pixel on any display.
private struct ReadingListRow: ViewModifier {
    @Environment(\.pixelLength) private var pixelLength
    @Environment(\.colorScheme) private var colorScheme
    let divider: Bool
    let insets: EdgeInsets
    var grouped = false

    func body(content: Content) -> some View {
        content
            .listRowInsets(insets)
            .listRowSeparator(.hidden)
            .listRowBackground((grouped ? Color(uiColor: .secondarySystemGroupedBackground) : .clear).overlay(alignment: .bottom) {
                if divider {
                    Color(rgb: colorScheme == .dark ? 0x323235 : 0xE5E5EA)
                        .frame(height: pixelLength)
                        .padding(.leading, insets.leading + (grouped ? 40 : 0))
                        .padding(.trailing, insets.trailing)
                }
            })
    }
}

extension View {
    func groupedReadingRow(divider: Bool) -> some View {
        modifier(ReadingListRow(
            divider: divider,
            insets: EdgeInsets(top: 10, leading: 15, bottom: 10, trailing: 15),
            grouped: true
        ))
    }

    func readingListRow(divider: Bool, top: CGFloat = 15, bottom: CGFloat = 15, horizontal: CGFloat = 18) -> some View {
        modifier(ReadingListRow(
            divider: divider,
            insets: EdgeInsets(top: top, leading: horizontal, bottom: bottom, trailing: horizontal)
        ))
    }
}
#endif

#if os(iOS) || os(visionOS) || os(macOS)
private struct TopicContextMenu: ViewModifier {
    @Environment(CommunityDetailState.self) private var state
    @Environment(ThemeManager.self) private var themeManager
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @Environment(\.openWindow) private var openWindow
    let route: TopicRoute

    func body(content: Content) -> some View {
        let topicURL = state.url(forTopic: route.topicID)
        content.contextMenu {
            if supportsMultipleWindows {
                Button("Open In New Window", systemImage: "macwindow.badge.plus") {
                    openWindow(value: route)
                }
            }
            Link(destination: topicURL) {
                Label("Open Topic's Link", systemImage: "link")
            }
            ShareLink(item: topicURL)
        } preview: {
            TopicDetail(topicID: route.topicID)
                .frame(idealWidth: 400, idealHeight: 600)
                .environment(state)
                .environment(themeManager)
        }
    }
}
#endif

#Preview {
    List {
        TopicRows(topics: [.test], showCategory: true)
    }
    .environment(TopicsTabState())
    .environment(CommunityDetailState(community: .swift))
    .environment(ThemeManager())
}
