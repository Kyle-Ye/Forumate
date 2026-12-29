//
//  ModelDecodingTests.swift
//
//
//  Created by Kyle on 2026/12/21.
//

import DiscourseClient
import DiscourseModel
import XCTest

/// Decoding regressions found by checking real responses from several Discourse forums
final class ModelDecodingTests: XCTestCase {
    private func decode<T: Decodable>(_ type: T.Type, fixture path: String) throws -> T {
        let baseResourceURL = try XCTUnwrap(Bundle.module.resourceURL)
        let data = try Data(contentsOf: baseResourceURL.appending(path: "Fixtures").appending(path: path))
        return try JSONDecoder.discourse.decode(T.self, from: data)
    }
    
    private func decode<T: Decodable>(_ type: T.Type, json: String) throws -> T {
        try JSONDecoder.discourse.decode(T.self, from: Data(json.utf8))
    }
    
    // MARK: - Tag
    
    func testTagObjects() throws {
        let listing = try decode(Listing.self, fixture: "Listing/meta.json")
        let tags = listing.topicList.topics.flatMap(\.tags)
        XCTAssertFalse(tags.isEmpty)
        XCTAssertTrue(tags.allSatisfy { $0.id != nil && !$0.name.isEmpty && !$0.slug.isEmpty })
        
        let topic = try decode(Topic.self, fixture: "Topic/meta.json")
        XCTAssertEqual(topic.tags.map(\.name), ["discourse-hub", "android-app"])
        XCTAssertEqual(topic.tags.first?.id, 48)
    }
    
    func testLegacyStringTags() throws {
        let listing = try decode(Listing.self, fixture: "Listing/swift-forums-2023.json")
        let tags = listing.topicList.topics.flatMap(\.tags)
        XCTAssertTrue(tags.contains(Tag(name: "sourcekit-lsp")))
        XCTAssertTrue(tags.allSatisfy { $0.id == nil && $0.slug == $0.name })
    }
    
    // MARK: - Post
    
    func testPostWithoutName() throws {
        let topic = try decode(Topic.self, fixture: "Topic/openai.json")
        let posts = try XCTUnwrap(topic.postStream?.posts)
        XCTAssertTrue(posts.contains { $0.name == nil })
    }
    
    func testPostStreamIDs() throws {
        let topic = try decode(Topic.self, fixture: "Topic/meta.json")
        let postStream = try XCTUnwrap(topic.postStream)
        XCTAssertFalse(postStream.stream.isEmpty)
        XCTAssertTrue(Set(postStream.posts.map(\.id)).isSubset(of: postStream.stream))
    }
    
    // MARK: - Topic
    
    func testDisplayReplyCountExcludesOpenerAndPreservesUnknownTotals() throws {
        let samples: [(Int?, Int?)] = [(nil, nil), (-1, 0), (0, 0), (1, 0), (2, 1), (111, 110)]
        for (posts, replies) in samples {
            var json: [String: Any] = [
                "id": 1, "created_at": "2026-12-21T08:00:00.000Z",
                "title": "Hello", "fancy_title": "Hello", "reply_count": 7,
            ]
            json["posts_count"] = posts
            let data = try JSONSerialization.data(withJSONObject: json)
            let topic = try JSONDecoder.discourse.decode(Topic.self, from: data)
            XCTAssertEqual(topic.displayReplyCount, replies)
            XCTAssertEqual(topic.replyCount, 7, "Keep the service's reply_count as a separate field")
        }
    }

    func testPrivateMessageTopic() throws {
        let topic = try decode(Topic.self, json: """
        {
            "id": 1,
            "category_id": null,
            "created_at": "2026-12-21T08:00:00.000Z",
            "last_posted_at": null,
            "title": "Hello",
            "fancy_title": "Hello",
            "posts_count": 1
        }
        """)
        XCTAssertNil(topic.categoryID)
        XCTAssertEqual(topic.lastPostedAt, topic.createdAt)
        XCTAssertEqual(topic.tags, [])
    }
}
