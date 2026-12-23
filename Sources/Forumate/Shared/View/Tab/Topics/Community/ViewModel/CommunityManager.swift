//
//  CommunityManager.swift
//  Forumate
//
//  Created by Kyle on 2023/6/10.
//

import DiscourseKit
import Foundation
import os.log

final class CommunityManager {
    static let shared = CommunityManager()
    private init() {}
    
    private static let logger = Logger(subsystem: Logger.subsystem, category: "CommunityManager")
    
    func createCommunity(_ url: URL) async throws -> Community {
        let logger = CommunityManager.logger
        logger.trace("Create community begin: \(url)")
        let client = Client(baseURL: url)
        logger.trace("Fetch site info begin")
        do {
            let info = try await client.fetchSiteBasicInfo()
            logger.trace("Fetch site info success: \(info.title)")
            logger.trace("Create community end: \(url)")
            return Community(host: url, title: info.title, icon: info.iconURL)
        } catch {
            logger.error("\(error.localizedDescription)")
            throw error
        }
    }

    /// Builds the root URL of a community from user input such as `forums.example.com`.
    static func communityURL(from input: String) -> URL? {
        let input = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty,
              var components = URLComponents(string: input.contains("://") ? input : "https://\(input)"),
              components.scheme == "https",
              let host = components.host,
              host.contains(".")
        else { return nil }
        components.host = host.lowercased()
        components.path = components.path.hasSuffix("/") ? String(components.path.dropLast()) : components.path
        components.query = nil
        components.fragment = nil
        return components.url
    }
}

extension SiteBasicInfo {
    /// `AsyncImage` can't decode SVG, so fall back to the favicon for communities with an SVG touch icon.
    fileprivate var iconURL: URL? {
        guard let appleTouchIconURL, appleTouchIconURL.pathExtension.lowercased() != "svg" else {
            return faviconURL
        }
        return appleTouchIconURL
    }
}
