//
//  StubURLProtocol.swift
//
//
//  Created by Kyle on 2026/12/21.
//

import Foundation

/// A URLProtocol that answers requests with registered stub responses instead of hitting the network
final class StubURLProtocol: URLProtocol {
    struct Stub {
        var statusCode = 200
        var headers = ["Content-Type": "application/json"]
        var data = Data()
    }

    private static let lock = NSLock()
    private static var stubs: [String: Stub] = [:]

    static func register(_ stub: Stub, method: String = "GET", for url: URL) {
        lock.withLock { stubs[key(method: method, url: url)] = stub }
    }

    static func removeAll() {
        lock.withLock { stubs.removeAll() }
    }

    private static func key(method: String, url: URL) -> String {
        "\(method) \(url.absoluteString)"
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url,
              let stub = Self.lock.withLock({ Self.stubs[Self.key(method: request.httpMethod ?? "GET", url: url)] }),
              let response = HTTPURLResponse(url: url, statusCode: stub.statusCode, httpVersion: "HTTP/1.1", headerFields: stub.headers)
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: stub.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

extension URLSession {
    /// A session whose requests are served by ``StubURLProtocol``
    static let stubbed: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }()
}
