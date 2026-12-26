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

    // MARK: - Community overview

    private(set) var categoriesFailed = false
    private(set) var topicsFailed = false
    @ObservationIgnored private var categoryRequest: UUID?
    @ObservationIgnored private var latestRequest: UUID?

    func loadOverview(refresh: Bool = false) async {
        // A partial retry must not reorder the other, already visible list.
        let needsCategories = refresh || categories == nil
        let needsTopics = refresh || latestTopics == nil
        async let categoriesLoad: Void = needsCategories ? loadCategories() : ()
        async let topicsLoad: Void = needsTopics ? loadLatestTopics() : ()
        _ = await (categoriesLoad, topicsLoad)
    }

    // MARK: - Category

    private(set) var categories: [Category]?
    private var siteCategories: [Category.ID: Category] = [:]

    func loadCategories() async {
        let request = UUID()
        categoryRequest = request
        categoriesFailed = false
        do {
            async let site = client.fetchSite()
            async let categoryList = client.fetchCategories()
            let (all, roots) = try await (site.categories, categoryList.categories)
            try Task.checkCancellation()
            guard categoryRequest == request else { return }
            siteCategories = Dictionary(all.map { ($0.id, $0) }) { first, _ in first }
            categories = roots
        } catch {
            guard categoryRequest == request else { return }
            categoriesFailed = !Task.isCancelled || categories == nil
        }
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
    private(set) var topicDetails: [Topic.ID: TopicPages] = [:]
    private var replyTotals: [Topic.ID: (activity: Date, count: Int?)] = [:]

    func loadLatestTopics() async {
        let request = UUID()
        latestRequest = request
        topicsFailed = false
        do {
            let latest = try await client.fetchLatest()
            try Task.checkCancellation()
            guard latestRequest == request else { return }
            rememberTotals(in: latest.topicList.topics)
            latestTopics = latest.topicList.topics
            add(latest.users)
        } catch {
            guard latestRequest == request else { return }
            topicsFailed = !Task.isCancelled || latestTopics == nil
        }
    }

    private(set) var failedCategoryTopics = Set<Category.ID>()
    @ObservationIgnored private var categoryLoads: [Category.ID: Task<Void, Never>] = [:]

    func loadTopics(in category: Category) async {
        let id = category.id
        if let pending = categoryLoads[id] { return await pending.value }
        failedCategoryTopics.remove(id)
        let request = Task {
            defer { categoryLoads[id] = nil }
            do {
                let listing = try await client.fetchCategoryDetail(category)
                rememberTotals(in: listing.topicList.topics)
                categoryTopics[id] = listing.topicList.topics
                add(listing.users)
            } catch {
                failedCategoryTopics.insert(id)
            }
        }
        categoryLoads[id] = request
        await request.value
    }

    private(set) var failedTopics = Set<Topic.ID>()
    @ObservationIgnored private var topicLoads: [Topic.ID: Task<Void, Never>] = [:]

    // The context-menu preview and reader share a request. Closing either view
    // must not cancel the other one's load or replace a successful refresh.
    func loadTopicDetail(id: Topic.ID, refresh: Bool = false) async {
        if let pending = topicLoads[id] { return await pending.value }
        failedTopics.remove(id)
        let request = Task {
            defer { topicLoads[id] = nil }
            do {
                let topic = try await client.fetchTopicDetail(id: id)
                let pages = TopicPages(
                    topic: topic,
                    previous: refresh ? nil : topicDetails[id],
                    recheckStream: { [client] in
                        let latest = try await client.fetchTopicDetail(id: id)
                        guard latest.id == id else { throw ClientError.invalidResponse }
                        return latest.postStream?.stream ?? []
                    },
                    fetch: { [client] ids in try await client.fetchTopicPosts(id: id, postIDs: ids) }
                )
                guard topic.id == id, let pages else { throw ClientError.invalidResponse }
                // A partial first response must not promote a reply to opener.
                if pages.posts.isEmpty { await pages.loadNext() }
                guard !pages.posts.isEmpty else { throw ClientError.invalidResponse }
                rememberTotals(in: [topic])
                topicDetails[id] = pages
            } catch {
                failedTopics.insert(id)
            }
        }
        topicLoads[id] = request
        await request.value
    }

    /// The most detailed version of the topic loaded so far.
    func topic(for id: Topic.ID) -> Topic? {
        topicDetails[id]?.topic
            ?? latestTopics?.first { $0.id == id }
            ?? categoryTopics.values.lazy.flatMap(\.self).first { $0.id == id }
    }

    /// A list refresh can be newer than a cached thread (or vice versa).
    /// Keep one count for the same activity across all three entry points;
    /// a missing total on the freshest response is unknown, not zero.
    func rememberTotals(in topics: [Topic]) {
        for topic in topics {
            if let previous = replyTotals[topic.id] {
                if previous.activity > topic.lastPostedAt { continue }
                // A sparse listing for the same activity has no newer information.
                if previous.activity == topic.lastPostedAt, topic.postsCount == nil { continue }
            }
            replyTotals[topic.id] = (topic.lastPostedAt, topic.displayReplyCount)
        }
    }

    func displayReplyCount(for topic: Topic) -> Int? {
        guard let total = replyTotals[topic.id] else { return topic.displayReplyCount }
        return total.count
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
