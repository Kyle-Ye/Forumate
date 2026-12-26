//
//  Client+Topic.swift
//
//
//  Created by Kyle on 2023/5/22.
//

import DiscourseModel
import Foundation

extension Client {
    public func fetchTopicDetail(id: Int) async throws -> Topic {
        try await _apiCollection.topicDetail(id: id)
    }

    /// Fetches the visible posts for a batch of IDs from the topic's post stream.
    public func fetchTopicPosts(id: Topic.ID, postIDs: [Post.ID]) async throws -> [Post] {
        try await _apiCollection.topicPosts(id: id, postIDs: postIDs)
    }
}
