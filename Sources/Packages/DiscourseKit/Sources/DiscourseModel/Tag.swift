//
//  Tag.swift
//
//
//  Created by Kyle on 2026/12/21.
//

import Foundation

public struct Tag: Codable, Hashable {
    public let id: Int?
    public let name: String
    public let slug: String

    public init(id: Int? = nil, name: String, slug: String? = nil) {
        self.id = id
        self.name = name
        self.slug = slug ?? name
    }

    enum CodingKeys: String, CodingKey {
        case id, name, slug
    }

    /// Newer Discourse versions return `{"id": 1, "name": "swift", "slug": "swift"}`,
    /// while older versions return the tag name as a plain string.
    public init(from decoder: Decoder) throws {
        if let name = try? decoder.singleValueContainer().decode(String.self) {
            self.init(name: name)
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try container.decodeIfPresent(Int.self, forKey: .id),
            name: try container.decode(String.self, forKey: .name),
            slug: try container.decodeIfPresent(String.self, forKey: .slug)
        )
    }
}
