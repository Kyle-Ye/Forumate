//
//  Community
//  Forumate
//
//  Created by Kyle on 2023/4/19.
//

import DiscourseKit
import Foundation
import SwiftData

@Model
final class Community {
    private(set) var id = UUID()
    private(set) var host: URL!
    private(set) var title = ""
    private(set) var icon: URL?
    
    /// Pinned by user
    var pin = false
    
    /// Sort Index
    var sortIndex = 0
    
    init(host: URL, title: String = "", icon: URL? = nil) {
        self.host = host
        self.title = title
        self.icon = icon
    }
}

#if os(iOS)
extension Community {
    static func nextSortIndex(in communities: [Community], pinned: Bool) -> Int {
        (communities.lazy.filter { $0.pin == pinned }.map(\.sortIndex).max() ?? -1) + 1
    }

    func togglePin(in communities: [Community]) {
        // Each group has its own ordering; an index in the old group may
        // already be occupied in the new one, including by a filtered-out row.
        sortIndex = Self.nextSortIndex(in: communities, pinned: !pin)
        pin.toggle()
    }
}
#endif
