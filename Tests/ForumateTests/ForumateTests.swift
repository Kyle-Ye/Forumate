//
//  ForumateTests.swift
//  ForumateTests
//
//  Created by Kyle on 2023/5/21.
//

import StoreKit
import StoreKitTest
import SwiftUI
import XCTest
@testable import Forumate

@MainActor
final class ForumateTests: XCTestCase {
    private func makeCommunity(_ host: String) -> Community {
        Community(host: URL(string: "https://\(host)")!, title: host)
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
