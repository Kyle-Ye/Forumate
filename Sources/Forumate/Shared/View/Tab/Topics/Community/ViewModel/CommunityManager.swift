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

    /// Older records may have a mixed-case host, trailing slash or query. Match the
    /// normalized roots, not just hosts: a server can serve several forum paths.
    static func savedCommunity(at url: URL, in communities: [Community]) -> Community? {
        guard let root = communityURL(from: url.absoluteString) else { return nil }
        return communities.first { community in
            guard let saved = community.host else { return false }
            return communityURL(from: saved.absoluteString) == root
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
        // This URL is checked again before insertion. Removing all terminal
        // slashes in one pass keeps matching idempotent without decoding %2F.
        var path = components.percentEncodedPath
        while path.last == "/" { path.removeLast() }
        components.percentEncodedPath = path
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
