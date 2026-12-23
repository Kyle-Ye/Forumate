//
//  TopicRoute.swift
//  Forumate
//
//  Created by Kyle on 2023/6/3.
//

import Foundation

/// Identifies a topic across list selections, navigation stacks and windows.
struct TopicRoute: Codable, Hashable {
    let communityID: UUID
    let topicID: Int
}
