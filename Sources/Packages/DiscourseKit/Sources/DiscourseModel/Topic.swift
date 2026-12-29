//
//  Topic.swift
//
//
//  Created by Kyle on 2023/5/22.
//

import Foundation

public struct Topic: Codable, Hashable, Identifiable {
    public let id: Int
    /// `nil` for private messages
    public let categoryID: Int?
    public let createdAt: Date
    public let title: String
    public let fancyTitle: String
    /// Includes the opening post. Some listings omit the total.
    public let postsCount: Int?
    /// New posts count
    public let newPosts: Int
    public let tags: [Tag]
    public let imageURL: URL?
    public let posters: [Poster]
    public let closed: Bool
    
    // MARK: - Pin Info

    public let pinned: Bool
    public let pinnedGlobally: Bool
    
    // MARK: - Last Posted Info

    public let lastPostedAt: Date
    public let lastPosterUsername: String
    
    public let postStream: PostStream?
    public let details: TopicDetails?
    
    public let replyCount: Int
    
    enum CodingKeys: String, CodingKey {
        case id
        case categoryID = "category_id"
        case createdAt = "created_at"
        case title
        case fancyTitle = "fancy_title"
        case postsCount = "posts_count"
        case newPosts = "new_posts"
        case tags
        case imageURL = "image_url"
        case posters
        case closed
        
        case pinned
        case pinnedGlobally = "pinned_globally"
        
        case lastPostedAt = "last_posted_at"
        case lastPosterUsername = "last_poster_username"
        
        case postStream = "post_stream"
        case details
        
        case replyCount = "reply_count"
    }
    
    public init(from decoder: Decoder) throws {
        let container: KeyedDecodingContainer = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(Int.self, forKey: .id)
        categoryID = try container.decodeIfPresent(Int.self, forKey: .categoryID)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        title = try container.decode(String.self, forKey: .title)
        fancyTitle = try container.decode(String.self, forKey: .fancyTitle)
        postsCount = try container.decodeIfPresent(Int.self, forKey: .postsCount)
        newPosts = try container.decodeIfPresent(Int.self, forKey: .newPosts) ?? 0
        tags = try container.decodeIfPresent([Tag].self, forKey: .tags) ?? []
        imageURL = try container.decodeIfPresent(URL.self, forKey: .imageURL)
        posters = try container.decodeIfPresent([Poster].self, forKey: .posters) ?? []
        closed = try container.decodeIfPresent(Bool.self, forKey: .closed) ?? false
        pinned = try container.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
        pinnedGlobally = try container.decodeIfPresent(Bool.self, forKey: .pinnedGlobally) ?? false
        lastPostedAt = try container.decodeIfPresent(Date.self, forKey: .lastPostedAt) ?? createdAt
        let lastPosterUsername = try container.decodeIfPresent(String.self, forKey: .lastPosterUsername)
        postStream = try container.decodeIfPresent(PostStream.self, forKey: .postStream)
        details = try container.decodeIfPresent(TopicDetails.self, forKey: .details)
        self.lastPosterUsername = lastPosterUsername ?? details?.lastPoster.username ?? ""
        replyCount = try container.decodeIfPresent(Int.self, forKey: .replyCount) ?? 0
    }
}

extension Topic {
    /// Count every post after the opener, independently of the service’s reply_count field.
    public var displayReplyCount: Int? {
        postsCount.map { $0 > 0 ? $0 - 1 : 0 }
    }

    public var op: Poster? {
        posters.first(where: \.isOP)
    }
}
