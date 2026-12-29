//
//  TopicDetailWindow.swift
//  Forumate
//
//  Created by Kyle on 2026/12/23.
//

import SwiftData
import SwiftUI

/// The root view of a window dedicated to a single topic.
struct TopicDetailWindow: View {
    @Environment(AppState.self) private var appState
    @Query private var communities: [Community]
    private let route: TopicRoute?

    init(route: TopicRoute?) {
        self.route = route
        let communityID = route?.communityID ?? UUID()
        _communities = Query(filter: #Predicate { $0.id == communityID })
    }

    var body: some View {
        NavigationStack {
            if let route, let community = communities.first {
                TopicDetail(topicID: route.topicID)
                    .environment(appState.state(for: community))
            } else {
                ContentUnavailableView("Topic Unavailable", systemImage: "doc.text.image")
            }
        }
    }
}
