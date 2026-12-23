//
//  AppState.swift
//  Forumate
//
//  Created by Kyle on 2023/5/8.
//

import Combine
import DiscourseKit
import Foundation
import OpenSwiftUI

@MainActor
class AppState: ObservableObject {
    private static let isFirstLaunchKey = "is_first_launch"
    private static let starterIntroVersionKey = "starter_intro_version"

    var isFirstLaunch: Bool {
        if UserDefaults.standard.object(forKey: Self.isFirstLaunchKey) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: Self.isFirstLaunchKey)
    }

    private var starterIntroVersion: Int {
        get { UserDefaults.standard.integer(forKey: Self.starterIntroVersionKey) }
        set {
            objectWillChange.send()
            UserDefaults.standard.set(newValue, forKey: Self.starterIntroVersionKey)
        }
    }

    var shouldShowStarterIntro: Bool { starterIntroVersion < AppInfo.starterIntroVersion }

    func didFirstLaunch() throws {
        objectWillChange.send()
        UserDefaults.standard.set(false, forKey: Self.isFirstLaunchKey)
    }

    func updateStarterIntro() {
        starterIntroVersion = AppInfo.starterIntroVersion
    }

    // MARK: Cache

    private var memoryCache: [UUID: Cache] = [:]

    typealias Cache = [String: Any]

    func cache<Value>(id: UUID, endPoint: Endpoint<Value>, value: Value) {
        var cache = memoryCache[id] ?? Cache()
        cache[endPoint.rawValue] = value
        memoryCache[id] = cache
    }

    func get<Value>(id: UUID, endPoint: Endpoint<Value>) -> Value? {
        memoryCache[id]?[endPoint.rawValue] as? Value
    }

    func fetchCategory(communityID: UUID, categoryID: Int) -> Category? {
        guard let site = get(id: communityID, endPoint: .site),
              let subcategory = site.categories.first(where: { $0.id == categoryID }) else {
            return nil
        }
        return subcategory
    }
}
