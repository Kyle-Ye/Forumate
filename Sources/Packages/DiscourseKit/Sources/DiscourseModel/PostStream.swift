//
//  PostStream.swift
//
//
//  Created by Kyle on 2023/6/2.
//

import Foundation

public struct PostStream: Codable, Hashable {
    public let posts: [Post]
    /// IDs of all posts in the topic, including those not loaded in `posts`
    public let stream: [Int]
    
    enum CodingKeys: String, CodingKey {
        case posts
        case stream
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        posts = try container.decodeIfPresent([Post].self, forKey: .posts) ?? []
        stream = try container.decodeIfPresent([Int].self, forKey: .stream) ?? []
    }
}
