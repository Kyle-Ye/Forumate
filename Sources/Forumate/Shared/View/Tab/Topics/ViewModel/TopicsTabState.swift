//
//  TopicsTabState.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import Foundation
import Observation
import SwiftUI

/// The single source of truth for navigation in the Topics tab.
///
/// Split view columns bind to the individual selections, while platforms
/// without split view columns bind the same selections through ``stackPath``.
@MainActor
@Observable
final class TopicsTabState {
    var selectedCommunity: Community? {
        didSet {
            guard oldValue != selectedCommunity else { return }
            selectedCategories = []
            selectedTopic = nil
        }
    }

    var selectedCategories: [Category] = []
    var selectedTopic: TopicRoute?
    var columnVisibility: NavigationSplitViewVisibility = .all
    var preferredCompactColumn: NavigationSplitViewColumn = .sidebar

    enum Destination: Hashable {
        case community(Community)
        case category(Category)
        case topic(TopicRoute)
    }

    var stackPath: [Destination] {
        get {
            guard let selectedCommunity else { return [] }
            return [.community(selectedCommunity)]
                + selectedCategories.map(Destination.category)
                + (selectedTopic.map { [.topic($0)] } ?? [])
        }
        set {
            var community: Community?
            var categories: [Category] = []
            var topic: TopicRoute?
            for destination in newValue {
                switch destination {
                case let .community(value): community = value
                case let .category(value): categories.append(value)
                case let .topic(value): topic = value
                }
            }
            selectedCommunity = community
            selectedCategories = categories
            selectedTopic = topic
        }
    }
}
