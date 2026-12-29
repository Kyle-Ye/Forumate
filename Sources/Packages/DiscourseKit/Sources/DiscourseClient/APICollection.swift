//
//  APIClient.swift
//
//
//  Created by Kyle on 2023/5/21.
//

import DiscourseModel
import Foundation
internal import HTTPTypes
internal import HTTPTypesFoundation

class APICollectioin {
    init(baseURL: URL, session: URLSession) {
        self.baseURL = baseURL
        self.session = session
    }
    
    let baseURL: URL
    let session: URLSession
    let decoder: JSONDecoder = .discourse
    
    // MARK: - Site API
    
    func site() async throws -> Site {
        try await decodableRequest(.site)
    }
    
    func siteBasicInfo() async throws -> SiteBasicInfo {
        try await decodableRequest(.siteBasicInfo)
    }
    
    // MARK: - Category API
    
    func categories(includeSubcategories: Bool?) async throws -> CategoryList {
        try await decodableRequest(.categories, query: [
            .init(name: "include_subcategories", value: includeSubcategories?.description),
        ])
    }
    
    // MARK: - Listing API

    func latest(page: Int, order: Order? = nil, ascending: Bool? = nil) async throws -> Listing {
        try await decodableRequest(.latest, query: [
            .init(name: "page", value: page != 0 ? page.description : nil),
            .init(name: "order", value: order?.rawValue),
            .init(name: "ascending", value: ascending?.description),
        ])
    }
    
    func categoryDetail(slug: String, id: Int) async throws -> Listing {
        try await decodableRequest(.categoryDetail(slug: slug, id: id))
    }
    
    // MARK: - Topic API
    
    func topicDetail(id: Int) async throws -> Topic {
        try await decodableRequest(.topicDetail(id: id))
    }

    func topicPosts(id: Topic.ID, postIDs: [Post.ID]) async throws -> [Post] {
        guard !postIDs.isEmpty else { return [] }
        let query = postIDs.map { URLQueryItem(name: "post_ids[]", value: $0.description) }
        let response = try await decodableRequest(.topicPosts(id: id), query: query)
        return response.postStream.posts
    }

    // MARK: - User API Keys

    func userAPIKeyHead() async throws -> UserAPINewHeadResponse {
        let (_, response) = try await send(.userAPIKeyHeader, method: .head)
        guard let versionString = response.headerFields[.authAPIVersion],
              let version = Int(versionString) else {
            throw ClientError.invalidResponse
        }
        return UserAPINewHeadResponse(authAPIVersion: version)
    }
    
    // MARK: - Request
    
    private func decodableRequest<Value: Codable>(
        _ endpoint: Endpoint<Value>,
        query: [URLQueryItem] = []
    ) async throws -> Value {
        let (data, response) = try await send(endpoint, query: query)
        guard response.headerFields[.contentType]?.contains("application/json") == true else {
            throw ClientError.invalidResponse
        }
        return try decoder.decode(Value.self, from: data)
    }
    
    private func send(
        _ endpoint: Endpoint<some Codable>,
        method: HTTPRequest.Method = .get,
        query: [URLQueryItem] = []
    ) async throws -> (Data, HTTPResponse) {
        var url = baseURL.appending(path: endpoint.rawValue)
        let queryItems = query.filter { $0.value != nil }
        if !queryItems.isEmpty {
            url.append(queryItems: queryItems)
        }
        let (data, response) = try await session.data(for: HTTPRequest(method: method, url: url))
        guard response.status.kind == .successful else {
            throw ClientError.unexpectedStatusCode(response.status.code)
        }
        return (data, response)
    }
}

extension HTTPField.Name {
    fileprivate static let authAPIVersion = HTTPField.Name("Auth-Api-Version")!
}
