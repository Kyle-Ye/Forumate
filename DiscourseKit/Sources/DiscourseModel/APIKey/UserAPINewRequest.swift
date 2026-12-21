//
//  UserAPINewRequest.swift
//
//
//  Created by Kyle on 2023/11/26.
//

import Foundation

public struct UserAPINewRequest {
    public init(
        applicationName: String,
        clientID: String,
        nonce: String,
        scopes: [UserAPINewRequest.Scope],
        publicKey: String,
        authRedirect: URL? = nil,
        padding: Padding? = nil
    ) {
        self.applicationName = applicationName
        self.clientID = clientID
        self.nonce = nonce
        self.scopes = scopes
        self.publicKey = publicKey
        self.authRedirect = authRedirect
        self.padding = padding
    }

    public let applicationName: String
    public let clientID: String
    public let nonce: String
    public let scopes: [Scope]
    public let publicKey: String
    public let authRedirect: URL?
    /// RSA padding used to encrypt the payload. The server defaults to `pkcs1` when `nil`.
    public let padding: Padding?

    public enum Scope: String, CaseIterable {
        case read
        case write
        case messageBus = "message_bus"
        case push
        case oneTimePassword = "one_time_password"
        case notifications
        case sessionInfo = "session_info"
        case bookmarksCalendar = "bookmarks_calendar"
        case userStatus = "user_status"
    }

    public enum Padding: String, CaseIterable {
        case pkcs1
        case oaep
    }
}
