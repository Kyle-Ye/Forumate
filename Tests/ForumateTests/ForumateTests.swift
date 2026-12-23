//
//  ForumateTests.swift
//  ForumateTests
//
//  Created by Kyle on 2023/5/21.
//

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
