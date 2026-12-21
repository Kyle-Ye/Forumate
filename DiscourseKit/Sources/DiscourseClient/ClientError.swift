//
//  ClientError.swift
//
//
//  Created by Kyle on 2026/12/21.
//

import Foundation

/// Errors thrown by ``Client`` when a Discourse server returns an unexpected response
public enum ClientError: Error, Equatable {
    /// The server responded with a non-2xx status code
    case unexpectedStatusCode(Int)
    /// The response is missing an expected header or has an unexpected content type
    case invalidResponse
}
