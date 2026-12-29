//
//  ForumateTests.swift
//  ForumateTests
//
//  Created by Kyle on 2023/5/21.
//

import DiscourseKit
import StoreKit
import StoreKitTest
import SwiftData
import SwiftUI
import XCTest
@testable import Forumate

@MainActor
final class ForumateTests: XCTestCase {
    private func makeCommunity(_ host: String) -> Community {
        Community(host: URL(string: "https://\(host)")!, title: host)
    }

    // MARK: - Localization

    #if os(iOS)
    func testGeneralPreferencesStillReadTheirOriginalValues() {
        // These strings are persisted by AppStorage. Changing a label must not reset a preference.
        XCTAssertEqual(SplitViewStyleTypeSetting.key, "split_view_style_type")
        XCTAssertEqual(PickerStyleTypeSetting.key, "picker_style_type")
        XCTAssertEqual(OpenLinkTypeSetting.key, "open_link_type")
        XCTAssertEqual(SplitViewStyleType(rawValue: "Prominent Detail"), .prominentDetail)
        XCTAssertEqual(PickerStyleType(rawValue: "Navigation Link"), .navigationLink)
        XCTAssertEqual(PickerStyleType(rawValue: "Palette"), .palette)
        XCTAssertEqual(OpenLinkType(rawValue: "In-App Safari"), .modal)
        XCTAssertEqual(OpenLinkType(rawValue: "Safari App"), .safari)
        XCTAssertEqual(SplitViewStyleType.prominentDetail.title, "Prioritize Details")
        XCTAssertEqual(PickerStyleType.navigationLink.title, "Separate Page")
        XCTAssertEqual(PickerStyleType.palette.title, "Horizontal Row")
        XCTAssertEqual(OpenLinkType.modal.title, "In Forumate")
        XCTAssertEqual(OpenLinkType.safari.title, "Outside Forumate")
    }

    func testOnlyPaletteUsesShortPreferenceLabels() {
        XCTAssertEqual(SplitViewStyleType.prominentDetail.displayTitle(for: .palette), "Details First")
        XCTAssertEqual(PickerStyleType.navigationLink.displayTitle(for: .palette), "Page")
        XCTAssertEqual(PickerStyleType.palette.displayTitle(for: .palette), "Row")
        for style in PickerStyleType.allCases where style != .palette {
            for option in PickerStyleType.allCases {
                XCTAssertEqual(option.displayTitle(for: style), option.title)
            }
            for layout in SplitViewStyleType.allCases {
                XCTAssertEqual(layout.displayTitle(for: style), layout.title)
            }
        }
    }
    #endif

    func testBundledEnglishAndChineseCounts() throws {
        for language in ["en", "zh-Hans"] {
            let url = try XCTUnwrap(Bundle.main.url(forResource: language, withExtension: "lproj"))
            let bundle = try XCTUnwrap(Bundle(url: url))
            let locale = Locale(identifier: language)
            func count(_ key: String, _ value: Int) -> String {
                let format = bundle.localizedString(forKey: key, value: nil, table: nil)
                return String(format: format, locale: locale, arguments: [Int64(value)])
            }
            let english = language == "en"
            for n in 0...2 {
                XCTAssertEqual(count("%lld Replies", n), english ? "\(n) \(n == 1 ? "Reply" : "Replies")" : "\(n) 条回复")
                XCTAssertEqual(count("%lld Likes", n), english ? "\(n) \(n == 1 ? "Like" : "Likes")" : "\(n) 个赞")
                XCTAssertEqual(count("%lld Subcategories", n), english ? "\(n) \(n == 1 ? "subcategory" : "subcategories")" : "\(n) 个子类别")
            }
        }
    }

    // MARK: - Navigation

    func testChangingCommunityResetsDeeperLevels() {
        let state = TopicsTabState()
        let first = makeCommunity("a.example.com")
        state.selectedCommunity = first
        state.selectedCategories = [.evolution]
        state.selectedTopic = TopicRoute(communityID: first.id, topicID: 1)

        state.selectedCommunity = first
        XCTAssertEqual(state.selectedCategories, [.evolution])
        XCTAssertNotNil(state.selectedTopic)

        state.selectedCommunity = makeCommunity("b.example.com")
        XCTAssertTrue(state.selectedCategories.isEmpty)
        XCTAssertNil(state.selectedTopic)
    }

    func testStackPathMirrorsSelection() {
        let state = TopicsTabState()
        XCTAssertTrue(state.stackPath.isEmpty)

        let community = makeCommunity("a.example.com")
        let route = TopicRoute(communityID: community.id, topicID: 1)
        state.selectedCommunity = community
        state.selectedCategories = [.evolution]
        state.selectedTopic = route
        XCTAssertEqual(state.stackPath, [.community(community), .category(.evolution), .topic(route)])

        state.stackPath.removeLast()
        XCTAssertNil(state.selectedTopic)
        XCTAssertEqual(state.selectedCategories, [.evolution])

        state.stackPath.removeAll()
        XCTAssertNil(state.selectedCommunity)
    }

    func testBackFromSubcategoryReturnsOneLevelAtATime() {
        let state = TopicsTabState()
        let community = makeCommunity("forums.example.com")
        state.selectedCommunity = community
        state.selectedCategories = [.evolution, .announcements]
        state.selectedTopic = TopicRoute(communityID: community.id, topicID: 1)

        state.stackPath.removeLast()
        XCTAssertNil(state.selectedTopic)
        XCTAssertEqual(state.selectedCategories, [.evolution, .announcements])
        state.stackPath.removeLast()
        XCTAssertEqual(state.selectedCategories, [.evolution])
        state.stackPath.removeLast()
        XCTAssertEqual(state.stackPath, [.community(community)])
    }

    func testCommunityStateIsShared() {
        let appState = AppState()
        let community = makeCommunity("a.example.com")
        XCTAssertIdentical(appState.state(for: community), appState.state(for: community))
        XCTAssertNotIdentical(appState.state(for: community), appState.state(for: makeCommunity("b.example.com")))
    }

    func testBrowsingModeIsRestoredPerCommunity() throws {
        let first = makeCommunity("one.example.com")
        let second = makeCommunity("two.example.com")
        defer {
            for community in [first, second] {
                UserDefaults.standard.removePersistentDomain(forName: community.id.uuidString)
            }
        }
        CommunityDetailState(community: first).viewByType = .latest
        CommunityDetailState(community: second).viewByType = .categories
        XCTAssertEqual(CommunityDetailState(community: first).viewByType, .latest)
        XCTAssertEqual(CommunityDetailState(community: second).viewByType, .categories)
        #if os(iOS)
        XCTAssertEqual(Set(CommunityDetailState.ViewByType.allCases), [.latest, .categories])
        #endif
    }

    func testReplyCountAcrossSparseAndOutOfOrderListings() throws {
        let state = CommunityDetailState(community: makeCommunity("one.example.com"))
        func topic(_ posts: Int?, day: Int) throws -> Topic {
            var values: [String: Any] = [
                "id": 17, "title": "Question", "fancy_title": "Question",
                "created_at": "2026-12-20T00:00:00.000Z", "last_posted_at": "2026-12-\(day)T00:00:00.000Z",
            ]
            values["posts_count"] = posts
            return try JSONDecoder.discourse.decode(Topic.self, from: JSONSerialization.data(withJSONObject: values))
        }
        let detailed = try topic(2, day: 21)
        let sparse = try topic(nil, day: 21)
        state.rememberTotals(in: [detailed, sparse])
        XCTAssertEqual(state.displayReplyCount(for: sparse), 1)
        state.rememberTotals(in: [try topic(nil, day: 22), detailed])
        XCTAssertNil(state.displayReplyCount(for: detailed))
        state.rememberTotals(in: [try topic(4, day: 22)])
        XCTAssertEqual(state.displayReplyCount(for: detailed), 3)
    }

    // MARK: - Topic paging

    private func pagingTopic(
        _ posts: [Int], stream: [Int]? = nil, topicID: Int = 1,
        postsCount: Int? = nil, splitID: Int? = nil, cooked: String = "Original"
    ) throws -> Topic {
        let date = "2026-12-20T00:00:00.000Z"
        let rows = posts.map { id -> [String: Any] in
            let split = id == splitID
            return [
                "id": id, "post_number": split ? 2 : id, "post_type": split ? 3 : 1,
                "username": "tester", "avatar_template": "", "created_at": date, "cooked": cooked,
                "actions_summary": [], "action_code": split ? "split_topic" : "",
            ]
        }
        var page: [String: Any] = ["posts": rows]
        page["stream"] = stream
        let topic: [String: Any] = [
            "id": topicID, "title": "Topic", "fancy_title": "Topic", "created_at": date,
            "post_stream": page, "posts_count": postsCount ?? stream?.count ?? posts.count,
        ]
        return try JSONDecoder.discourse.decode(Topic.self, from: JSONSerialization.data(withJSONObject: topic))
    }

    private func pagingPosts(_ ids: [Int]) throws -> [Post] {
        try XCTUnwrap(pagingTopic(ids).postStream?.posts)
    }

    func testTopicPagesFollowStreamPastSplitAndPostNumberGaps() async throws {
        let first = [1, 90] + Array(9...18) + Array(20...27)
        let last = Array(28...37)
        let topic = try pagingTopic(first, stream: first + last, postsCount: 29, splitID: 90)
        let pages = try XCTUnwrap(TopicPages(topic: topic) { ids in
            XCTAssertEqual(ids, last)
            return try self.pagingPosts(Array(ids.reversed()))
        })
        XCTAssertEqual(pages.posts.map(\.id), first)
        XCTAssertEqual(pages.posts.filter(\.isSplit).map(\.id), [90])
        XCTAssertEqual(pages.nextID, 28)
        await pages.loadNext()
        XCTAssertEqual(pages.posts.map(\.id), first + last)
        XCTAssertNil(pages.nextID)
    }

    func testTopicPagesRetryMiddleBatchThenStopAtEnd() async throws {
        let order = Array(1...67)
        let topic = try pagingTopic(Array(1...20), stream: order)
        var requests: [[Int]] = []
        let pages = try XCTUnwrap(TopicPages(topic: topic) { ids in
            requests.append(ids)
            if requests.count == 2 { throw URLError(.timedOut) }
            return try self.pagingPosts(ids)
        })
        await pages.loadNext()
        await pages.loadNext()
        XCTAssertTrue(pages.failed)
        XCTAssertEqual(pages.posts.map(\.id), Array(1...40))
        await pages.loadNext()
        XCTAssertEqual(requests.count, 2)
        await pages.loadNext(retry: true)
        XCTAssertFalse(pages.failed)
        XCTAssertEqual(pages.nextID, 61)
        await pages.loadNext()
        XCTAssertNil(pages.nextID)
        await pages.loadNext()
        XCTAssertEqual(requests, [Array(21...40), Array(41...60), Array(41...60), Array(61...67)])
        XCTAssertEqual(pages.posts.map(\.id), order)
    }

    func testTopicPagesBufferBeyondGapAndRetryOnlyMissingIDsAfterEmptyResponse() async throws {
        let topic = try pagingTopic([1, 1, 3], stream: [1, 7, 7, 4, 3, 9] + Array(10...28))
        var requests: [[Int]] = []
        let pages = try XCTUnwrap(TopicPages(topic: topic) { ids in
            requests.append(ids)
            switch requests.count {
            case 1: return try self.pagingPosts([9, 9, 7, 99])
            case 2: return []
            default: return try self.pagingPosts(ids)
            }
        })
        XCTAssertEqual(pages.posts.map(\.id), [1])
        await pages.loadNext()
        XCTAssertTrue(pages.failed)
        XCTAssertEqual(pages.posts.map(\.id), [1, 7])
        await pages.loadNext(retry: true)
        XCTAssertTrue(pages.failed)
        await pages.loadNext()
        XCTAssertEqual(requests.count, 2)
        await pages.loadNext(retry: true)
        let retry = [4] + Array(10...28)
        XCTAssertEqual(requests, [[7, 4, 9] + Array(10...26), retry, retry])
        XCTAssertEqual(pages.posts.map(\.id), [1, 7, 4, 3, 9] + Array(10...28))
        XCTAssertFalse(pages.failed)
    }

    func testTopicPagesOnlySkipConfirmedRemovalAfterRetry() async throws {
        let topic = try pagingTopic([1], stream: [1, 2, 3, 4])
        var visible = [1, 2, 3, 4]
        let pages = try XCTUnwrap(TopicPages(topic: topic, recheckStream: { visible }) { ids in
            try self.pagingPosts(ids.filter { $0 != 2 })
        })
        await pages.loadNext()
        await pages.loadNext(retry: true)
        XCTAssertTrue(pages.failed)
        XCTAssertEqual(pages.posts.map(\.id), [1])
        visible = [1, 3, 4]
        await pages.loadNext(retry: true)
        XCTAssertFalse(pages.failed)
        XCTAssertEqual(pages.posts.map(\.id), visible)
        XCTAssertNil(pages.nextID)
    }

    func testTopicPagesRecoverMissingOpenerBeforeDisplayingReplies() async throws {
        let topic = try pagingTopic([2, 3], stream: [1, 2, 3])
        let pages = try XCTUnwrap(TopicPages(topic: topic) { ids in
            XCTAssertEqual(ids, [1])
            return try self.pagingPosts(ids)
        })
        XCTAssertTrue(pages.posts.isEmpty)
        await pages.loadNext()
        XCTAssertEqual(pages.posts.map(\.id), [1, 2, 3])
    }

    func testTopicPagesRequireInitialPostsAndNeverInventIDs() async throws {
        let empty = try pagingTopic([], stream: [1])
        XCTAssertNil(TopicPages(topic: empty) { _ in [] })
        for topic in try [pagingTopic([1], stream: [1]), pagingTopic([1, 3], postsCount: 25)] {
            let pages = try XCTUnwrap(TopicPages(topic: topic) { _ in
                XCTFail("No missing IDs to request")
                return []
            })
            await pages.loadNext()
            XCTAssertEqual(pages.posts, topic.postStream?.posts)
            XCTAssertNil(pages.nextID)
        }
    }

    func testTopicPagesRefreshReordersRetainedRowsAndReplacesFirstPage() async throws {
        let topic = try pagingTopic([1], stream: [1, 2, 3, 4])
        let old = try XCTUnwrap(TopicPages(topic: topic) { try self.pagingPosts($0) })
        await old.loadNext()
        let updated = try pagingTopic([1], stream: [1, 4, 2, 5], cooked: "Revised")
        let pages = try XCTUnwrap(TopicPages(topic: updated, previous: old) { ids in
            XCTAssertEqual(ids, [5])
            return try self.pagingPosts(ids)
        })
        XCTAssertEqual(pages.posts.map(\.id), [1, 4, 2])
        XCTAssertEqual(pages.posts.first?.cooked, "Revised")
        await pages.loadNext()
        XCTAssertEqual(pages.posts.map(\.id), [1, 4, 2, 5])
        let restored = try pagingTopic([1], stream: [1, 3])
        XCTAssertEqual(TopicPages(topic: restored, previous: pages) { _ in [] }?.nextID, 3)
        let other = try pagingTopic([1], stream: [1, 4], topicID: 2)
        XCTAssertEqual(TopicPages(topic: other, previous: pages) { _ in [] }?.nextID, 4)
    }

    func testTopicPagesConcurrentLoadsRequestRemainingIDsOnce() async throws {
        let topic = try pagingTopic(Array(1...20), stream: Array(1...35))
        var requests: [[Int]] = []
        let pages = try XCTUnwrap(TopicPages(topic: topic) { ids in
            requests.append(ids)
            await Task.yield()
            return try self.pagingPosts(ids)
        })
        let first = Task.immediate { await pages.loadNext() }
        await pages.loadNext()
        await first.value
        XCTAssertEqual(requests, [Array(21...35)])
        XCTAssertEqual(pages.posts.map(\.id), Array(1...35))
    }

    // MARK: - Community URL

    func testCommunityURL() {
        let expected = URL(string: "https://forums.example.com")
        for input in ["forums.example.com", " https://Forums.example.com/ ", "https://forums.example.com/?a=1#b"] {
            XCTAssertEqual(CommunityManager.communityURL(from: input), expected, input)
        }
        XCTAssertEqual(CommunityManager.communityURL(from: "example.com/forum/"), URL(string: "https://example.com/forum"))
        for input in ["", "example", "http://forums.example.com", "not a url"] {
            XCTAssertNil(CommunityManager.communityURL(from: input), input)
        }
    }

    func testSavedCommunityUsesNormalizedURLsWithoutMatchingOtherPaths() throws {
        let root = Community(host: try XCTUnwrap(URL(string: "https://Forums.Example.com/?old=1#title")), title: "Root")
        let child = makeCommunity("forums.example.com/discussion/")
        let saved = [root, child]
        func lookup(_ input: String) throws -> Community? {
            let url = try XCTUnwrap(CommunityManager.communityURL(from: input))
            return CommunityManager.savedCommunity(at: url, in: saved)
        }

        XCTAssertIdentical(try lookup("forums.example.com"), root)
        XCTAssertIdentical(try lookup("  https://FORUMS.example.com/?new=2#anchor  "), root)
        XCTAssertIdentical(try lookup("forums.example.com/discussion?filter=recent"), child)
        XCTAssertIdentical(try lookup("forums.example.com/discussion////?page=2"), child)
        XCTAssertIdentical(try lookup("forums.example.com///"), root)
        XCTAssertNil(try lookup("forums.example.com/discussion%2F"))
        XCTAssertNil(try lookup("forums.example.com/another"))
        XCTAssertNil(try lookup("beta.forums.example.com"))
    }

    #if os(iOS)
    func testPinThenAddAndUnpinMaintainsSeparateOrder() {
        let first = makeCommunity("first.example.com")
        first.togglePin(in: [first])
        XCTAssertTrue(first.pin)
        let second = makeCommunity("second.example.com")
        second.sortIndex = Community.nextSortIndex(in: [first], pinned: false)
        XCTAssertEqual(second.sortIndex, 0)
        first.togglePin(in: [first, second])
        XCTAssertFalse(first.pin)
        XCTAssertEqual(first.sortIndex, 1)
        second.togglePin(in: [first, second])
        first.togglePin(in: [first, second])
        XCTAssertLessThan(second.sortIndex, first.sortIndex)
    }

    func testDuplicateOpenDoesNotRevalidateOrWrite() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let store = try ModelContainer(for: Community.self, configurations: config)
        let context = store.mainContext
        let pinned = makeCommunity("Forums.example.com/")
        pinned.pin = true
        pinned.sortIndex = 9
        context.insert(pinned)
        try context.save()

        let input = try XCTUnwrap(URL(string: "https://forums.EXAMPLE.com/?filter=recent#title"))
        let saved = try await context.addCommunity(at: input) { _ in
            XCTFail("Opening a saved community must not contact the server")
            throw URLError(.notConnectedToInternet)
        }
        XCTAssertIdentical(saved, pinned)
        XCTAssertTrue(saved.pin)
        XCTAssertEqual(saved.sortIndex, 9)
        XCTAssertFalse(context.hasChanges)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Community>()), 1)
    }

    func testRechecksBeforeAddingAfterValidation() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let store = try ModelContainer(for: Community.self, configurations: config)
        let context = store.mainContext
        let root = makeCommunity("forums.example.com")
        root.sortIndex = 4
        context.insert(root)
        let child = try XCTUnwrap(URL(string: "https://forums.example.com/team/"))
        let added = try await context.addCommunity(at: child) { Community(host: $0, title: "Team") }
        XCTAssertFalse(added.pin)
        XCTAssertEqual(added.sortIndex, 5)
        XCTAssertEqual(added.host?.absoluteString, "https://forums.example.com/team")

        // A different add action completes while the request is in flight.
        let other = makeCommunity("social.example.com")
        let saved = try await context.addCommunity(at: other.host) { url in
            context.insert(other)
            try context.save()
            return Community(host: url, title: "Duplicate")
        }
        XCTAssertIdentical(saved, other)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Community>()), 3)
    }
    #endif

    // MARK: - Theme

    func testThemeColorsPersist() throws {
        let suite = "ForumateTests.theme"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let manager = ThemeManager(defaults: defaults)
        manager.enableCustomColor = true
        manager.lightColor = Color(rgb: 0x0A64FF)
        manager.appearanceState = .dark

        let restored = ThemeManager(defaults: defaults)
        XCTAssertEqual(restored.lightColor.hexRGBA, "0A64FFFF")
        XCTAssertEqual(restored.colorScheme, .dark)

        restored.enableCustomColor = false
        XCTAssertNil(defaults.string(forKey: "appearance_light_color"))
    }

    func testUnescapingHTMLEntities() {
        XCTAssertEqual("all &quot;official&quot; R&amp;D &amp;lt;".unescapingHTMLEntities, "all \"official\" R&D &lt;")
    }
}

@MainActor
final class PlusManagerTests: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        let configuration = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .appending(path: "../../Sources/Forumate/Shared/Store/Forumate.storekit")
            .standardizedFileURL
        session = try SKTestSession(contentsOf: configuration)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    override func tearDown() async throws {
        session.clearTransactions()
        session = nil
    }

    func testRestoresLifetimePurchaseOnLaunch() async throws {
        try await buyAndFinish("nonconsumable.pro_version")
        let manager = PlusManager()
        await waitUntil { manager.lifeTimeEntitlement }
        XCTAssertTrue(manager.lifeTimeEntitlement)
        XCTAssertTrue(manager.plusEntitlement)
    }

    func testRestoresActiveSubscriptionOnLaunch() async throws {
        try await buyAndFinish("subscribe.pro.monthly")
        let manager = PlusManager()
        await waitUntil { manager.subscriptionStatus == .active }
        XCTAssertEqual(manager.subscriptionStatus, .active)
        XCTAssertTrue(manager.plusEntitlement)
    }

    func testDoesNotGrantEntitlementWithoutPurchase() async throws {
        let manager = PlusManager()
        XCTAssertTrue(manager.isLoadingEntitlements)
        await waitUntil { !manager.isLoadingEntitlements }
        XCTAssertFalse(manager.isLoadingEntitlements)
        XCTAssertFalse(manager.plusEntitlement)
    }

    func testDoesNotRestoreRefundedLifetimePurchase() async throws {
        let transaction = try await buyAndFinish("nonconsumable.pro_version")
        try session.refundTransaction(identifier: UInt(transaction.id))
        try await Task.sleep(for: .seconds(1))
        let manager = PlusManager()
        try await Task.sleep(for: .seconds(1))
        XCTAssertFalse(manager.plusEntitlement)
    }

    func testRestoresSubscriptionInGracePeriodOnLaunch() async throws {
        session.billingGracePeriodIsEnabled = true
        session.shouldEnterBillingRetryOnRenewal = true
        try await buyAndFinish("subscribe.pro.monthly")
        try session.forceRenewalOfSubscription(productIdentifier: "subscribe.pro.monthly")
        try await Task.sleep(for: .seconds(1))
        let statuses = try await Product.SubscriptionInfo.status(for: PlusManager.groupID)
        XCTAssertEqual(statuses.first?.state, .inGracePeriod)
        let manager = PlusManager()
        await waitUntil { manager.subscriptionStatus == .active }
        XCTAssertEqual(manager.subscriptionStatus, .active)
    }

    func testRefundOfOldRenewalKeepsActiveSubscription() async throws {
        let transaction = try await buyAndFinish("subscribe.pro.monthly")
        try session.forceRenewalOfSubscription(productIdentifier: "subscribe.pro.monthly")
        try await Task.sleep(for: .seconds(1))
        let manager = PlusManager()
        await waitUntil { manager.subscriptionStatus == .active }
        try session.refundTransaction(identifier: UInt(transaction.id))
        try await Task.sleep(for: .seconds(2))
        XCTAssertEqual(manager.subscriptionStatus, .active)
    }

    func testRefundRevokesLifetimeEntitlementWhileRunning() async throws {
        let transaction = try await buyAndFinish("nonconsumable.pro_version")
        let manager = PlusManager()
        await waitUntil { manager.lifeTimeEntitlement }
        XCTAssertTrue(manager.lifeTimeEntitlement)
        try session.refundTransaction(identifier: UInt(transaction.id))
        await waitUntil { !manager.lifeTimeEntitlement }
        XCTAssertFalse(manager.plusEntitlement)
    }

    func testThemeSectionKeepsCustomColorForMemberOnLaunch() async throws {
        try await buyAndFinish("nonconsumable.pro_version")
        let themeManager = try makeCustomizedThemeManager()
        let manager = PlusManager()
        let window = try showThemeSection(themeManager: themeManager, plusManager: manager)
        defer { window.isHidden = true }
        await waitUntil { manager.plusEntitlement }
        try await Task.sleep(for: .seconds(1))
        XCTAssertTrue(manager.plusEntitlement)
        XCTAssertTrue(themeManager.enableCustomColor)
        XCTAssertEqual(themeManager.lightColor.hexRGBA, "0A64FFFF")
    }

    func testThemeSectionKeepsCustomColorWhenOldRenewalIsRefunded() async throws {
        let transaction = try await buyAndFinish("subscribe.pro.monthly")
        try session.forceRenewalOfSubscription(productIdentifier: "subscribe.pro.monthly")
        try await Task.sleep(for: .seconds(1))
        let themeManager = try makeCustomizedThemeManager()
        let manager = PlusManager()
        await waitUntil { manager.plusEntitlement }
        let window = try showThemeSection(themeManager: themeManager, plusManager: manager)
        defer { window.isHidden = true }
        try session.refundTransaction(identifier: UInt(transaction.id))
        try await Task.sleep(for: .seconds(2))
        XCTAssertTrue(manager.plusEntitlement)
        XCTAssertTrue(themeManager.enableCustomColor)
    }

    func testThemeSectionResetsCustomColorWithoutEntitlement() async throws {
        let themeManager = try makeCustomizedThemeManager()
        let window = try showThemeSection(themeManager: themeManager, plusManager: PlusManager())
        defer { window.isHidden = true }
        await waitUntil { !themeManager.enableCustomColor }
        XCTAssertFalse(themeManager.enableCustomColor)
    }

    private func makeCustomizedThemeManager() throws -> ThemeManager {
        let suite = "PlusManagerTests.theme"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        addTeardownBlock { defaults.removePersistentDomain(forName: suite) }
        let themeManager = ThemeManager(defaults: defaults)
        themeManager.enableCustomColor = true
        themeManager.lightColor = Color(rgb: 0x0A64FF)
        return themeManager
    }

    private func showThemeSection(themeManager: ThemeManager, plusManager: PlusManager) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: ThemeSection().environment(themeManager).environment(plusManager)
        )
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return window
    }

    @discardableResult
    private func buyAndFinish(_ productID: String) async throws -> StoreKit.Transaction {
        let transaction = try await session.buyProduct(identifier: productID)
        await transaction.finish()
        try await Task.sleep(for: .seconds(1))
        return transaction
    }

    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<50 where !condition() {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
}
