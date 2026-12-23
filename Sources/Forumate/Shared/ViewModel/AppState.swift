//
//  AppState.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import Foundation
import Observation

/// Owns the state shared by every scene of the app.
@MainActor
@Observable
final class AppState {
    @ObservationIgnored
    private var communityStates: [UUID: CommunityDetailState] = [:]

    /// Returns the same state for every column, stack level and window showing `community`.
    func state(for community: Community) -> CommunityDetailState {
        if let state = communityStates[community.id] {
            return state
        }
        let state = CommunityDetailState(community: community)
        communityStates[community.id] = state
        return state
    }
}
