//
//  CommunityDetailState.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import DiscourseKit
import Foundation
import Observation

typealias Category = DiscourseKit.Category

@MainActor
@Observable
final class CommunityDetailState {
    let community: Community

    @ObservationIgnored
    private let client: Client

    @ObservationIgnored
    private let defaults: UserDefaults?

    init(community: Community) {
        self.community = community
        client = Client(baseURL: community.host)
        defaults = UserDefaults(suiteName: community.id.uuidString)
        viewByType = defaults?.string(forKey: Self.viewByTypeKey)
            .flatMap(ViewByType.init(rawValue:)) ?? DefaultViewByTypeSetting.value
    }

    // MARK: - View By Type

    enum ViewByType: String, Hashable, CaseIterable, Unspecifiable {
        case categories
        case latest
        #if !os(iOS)
        case top
        case new
        case unread
        case bookmarks
        #endif

        static var unspecified: ViewByType { categories }
    }

    private static let viewByTypeKey = "view_by_type"

    var viewByType: ViewByType {
        didSet { defaults?.set(viewByType.rawValue, forKey: Self.viewByTypeKey) }
    }

    // MARK: - Category

    private(set) var categories: [Category]?
    private var siteCategories: [Category.ID: Category] = [:]

    func updateCategories() async throws {
        async let site = client.fetchSite()
        async let categoryList = client.fetchCategories()
        siteCategories = try await Dictionary(site.categories.map { ($0.id, $0) }) { first, _ in first }
        categories = try await categoryList.categories
    }

    func category(for id: Category.ID?) -> Category? {
        id.flatMap { siteCategories[$0] }
    }

    func subcategories(of category: Category) -> [Category] {
        category.subcategoryIDs.compactMap { siteCategories[$0] }
    }

    // MARK: - Topic

    private(set) var latestTopics: [Topic]?
    private(set) var categoryTopics: [Category.ID: [Topic]] = [:]
    private var topicDetails: [Topic.ID: Topic] = [:]

    func updateLatestTopics() async throws {
        let latest = try await client.fetchLatest()
        latestTopics = latest.topicList.topics
        add(latest.users)
    }

    func updateTopics(in category: Category) async throws {
        let listing = try await client.fetchCategoryDetail(category)
        categoryTopics[category.id] = listing.topicList.topics
        add(listing.users)
    }

    func updateTopicDetail(id: Topic.ID) async throws {
        topicDetails[id] = try await client.fetchTopicDetail(id: id)
    }

    /// The most detailed version of the topic loaded so far.
    func topic(for id: Topic.ID) -> Topic? {
        topicDetails[id]
            ?? latestTopics?.first { $0.id == id }
            ?? categoryTopics.values.lazy.flatMap(\.self).first { $0.id == id }
    }

    /// A detail request can return more recent activity than the row that opened it.
    /// Keep the row's author and tags, but use the freshest available total on both screens.
    func displayReplyCount(for topic: Topic) -> Int? {
        if let detail = topicDetails[topic.id], detail.lastPostedAt >= topic.lastPostedAt {
            return detail.displayReplyCount
        }
        return topic.displayReplyCount
    }

    func url(forTopic id: Topic.ID) -> URL {
        community.host.appending(components: "t", id.description)
    }

    // MARK: - User

    private var users: [User.ID: User] = [:]

    private func add(_ newUsers: some Sequence<User>) {
        for user in newUsers {
            users[user.id] = user
        }
    }

    func user(for id: User.ID) -> User? {
        users[id]
    }

    func avatarURL(for user: User) -> URL? {
        resolve(user.avatar(size: 96))
    }

    func avatarURL(for post: Post) -> URL? {
        resolve(post.avatar(size: 96))
    }

    private func resolve(_ url: URL?) -> URL? {
        url.flatMap { URL(string: $0.relativeString, relativeTo: community.host)?.absoluteURL }
    }

    // MARK: - User API Key

    func checkUserAPISupport() async throws -> Bool {
        try await client.fetchUserAPIKeyHead().authAPIVersion == 4
    }

    func generateUserAPIKey(from request: UserAPINewRequest) -> URL? {
        client.generateUserAPIKey(from: request)
    }
}

enum DefaultViewByTypeSetting: Setting {
    typealias Value = CommunityDetailState.ViewByType
    static var key: String { "default_view_by_type" }
}
