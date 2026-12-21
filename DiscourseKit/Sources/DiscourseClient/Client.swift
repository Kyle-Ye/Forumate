//
//  Client.swift
//
//
//  Created by Kyle on 2023/5/20.
//

import Foundation

/// A client to fetch Discourse Server infomation
public final class Client {
    // MARK: - Public Interface
    
    /// Init a discourse client with a baseURL
    /// - Parameters:
    ///   - baseURL: The base URL of the Discourse Server
    ///   - session: The URLSession used to perform requests
    public init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self._apiCollection = APICollectioin(baseURL: baseURL, session: session)
    }
    
    /// Check if the url is a discourse server
    public static func check(url: URL) async -> Bool {
        await Client(baseURL: url).check()
    }
    
    /// Check if the url is a discourse server
    public func check() async -> Bool {
        do {
            _ = try await _apiCollection.siteBasicInfo()
            return true
        } catch {
            return false
        }
    }
    
    // MARK: - Internal Implementation Detail

    let baseURL: URL
    
    let _apiCollection: APICollectioin
}
