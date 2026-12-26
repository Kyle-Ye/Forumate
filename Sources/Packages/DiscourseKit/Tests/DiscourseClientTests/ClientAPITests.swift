import DiscourseClient
import DiscourseModel
import XCTest

final class ClientAPITests: XCTestCase {
    private let baseURL = URL(string: "https://forums.swift.org")!
    private lazy var client = Client(baseURL: baseURL, session: .stubbed)
    
    override func tearDown() {
        StubURLProtocol.removeAll()
        super.tearDown()
    }
    
    // MARK: - Help functions

    private func registerMock(endpoint: Endpoint<some Codable>, baseURL: URL? = nil) throws {
        let baseResourceURL = try XCTUnwrap(Bundle.module.resourceURL)
        let resourceURL = baseResourceURL.appending(path: "Fixtures/swift-forums").appending(path: endpoint.rawValue)
        let mockedData = try Data(contentsOf: resourceURL)
        let url = (baseURL ?? self.baseURL).appending(path: endpoint.rawValue)
        StubURLProtocol.register(.init(data: mockedData), for: url)
    }
    
    // MARK: - Site API

    func testSiteAPI() async throws {
        try registerMock(endpoint: Endpoint.site)
        _ = try await client.fetchSite()
    }
    
    func testSiteBasicInfoAPI() async throws {
        try registerMock(endpoint: Endpoint.siteBasicInfo)
        _ = try await client.fetchSiteBasicInfo()
    }
    
    // MARK: - Category API

    func testCategoryAPI() async throws {
        try registerMock(endpoint: Endpoint.categories)
        _ = try await client.fetchCategories()
    }
    
    // MARK: - Listing API

    func testLatestAPI() async throws {
        try registerMock(endpoint: Endpoint.latest)
        let listing = try await client.fetchLatest()
        XCTAssertFalse(listing.topicList.topics.isEmpty)
        XCTAssertFalse(listing.users.isEmpty)
    }
    
    // MARK: - Topic API

    func testTopicAPI() async throws {
        let id = 8
        try registerMock(endpoint: Endpoint.topicDetail(id: id))
        let topic = try await client.fetchTopicDetail(id: id)
        XCTAssertEqual(topic.id, id)
        let postStream = try XCTUnwrap(topic.postStream)
        XCTAssertFalse(postStream.posts.isEmpty)
        XCTAssertTrue(Set(postStream.posts.map(\.id)).isSubset(of: postStream.stream))
    }

    func testTopicPostsPreservesBasePathAndDecodesPostsWithoutStream() async throws {
        let client = Client(baseURL: URL(string: "https://example.org/forum")!, session: .stubbed)
        let url = URL(string: "https://example.org/forum/t/8/posts.json?post_ids%5B%5D=35&post_ids%5B%5D=21")!
        let data = Data("""
        {
            "post_stream": {
                "posts": [{
                    "id": 21, "username": "alice", "avatar_template": "/avatar/{size}.png",
                    "created_at": "2026-12-21T08:00:00.000Z", "cooked": "<p>Reply</p>", "actions_summary": []
                }]
            }
        }
        """.utf8)
        StubURLProtocol.register(.init(data: data), for: url)

        let posts = try await client.fetchTopicPosts(id: 8, postIDs: [35, 21])
        XCTAssertEqual(posts.map(\.id), [21])
        XCTAssertEqual(posts.first?.cooked, "<p>Reply</p>")
    }

    func testTopicPostsSkipsEmptyRequest() async throws {
        let posts = try await client.fetchTopicPosts(id: 8, postIDs: [])
        XCTAssertTrue(posts.isEmpty)
    }

    func testTopicPostsPropagatesStatusCode() async throws {
        let url = URL(string: "https://forums.swift.org/t/8/posts.json?post_ids%5B%5D=21")!
        StubURLProtocol.register(.init(statusCode: 403), for: url)
        do {
            _ = try await client.fetchTopicPosts(id: 8, postIDs: [21])
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? ClientError, .unexpectedStatusCode(403))
        }
    }

    // MARK: - User API key API

    func testUserAPIKeyAPI() async throws {
        let url = baseURL.appending(path: Endpoint.userAPIKeyHeader.rawValue)
        StubURLProtocol.register(.init(headers: ["auth-api-version": "4"]), method: "HEAD", for: url)
        let header = try await client.fetchUserAPIKeyHead()
        XCTAssertEqual(header.authAPIVersion, 4)
    }
    
    func testGenerateUserAPIKeyURL() throws {
        let request = UserAPINewRequest(
            applicationName: "Forumate",
            clientID: "client",
            nonce: "nonce",
            scopes: [.read, .sessionInfo],
            publicKey: "key",
            padding: .oaep
        )
        let url = try XCTUnwrap(client.generateUserAPIKey(from: request))
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(components.path, "/user-api-key/new")
        let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })
        XCTAssertEqual(items["scopes"], "read,session_info")
        XCTAssertEqual(items["padding"], "oaep")
    }
    
    // MARK: - Request handling
    
    func testBaseURLPathIsPreserved() async throws {
        let baseURL = URL(string: "http://localhost:3000/forum")!
        try registerMock(endpoint: Endpoint.siteBasicInfo, baseURL: baseURL)
        let client = Client(baseURL: baseURL, session: .stubbed)
        _ = try await client.fetchSiteBasicInfo()
    }
    
    func testUnexpectedStatusCode() async throws {
        let url = baseURL.appending(path: Endpoint.site.rawValue)
        StubURLProtocol.register(.init(statusCode: 404), for: url)
        do {
            _ = try await client.fetchSite()
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? ClientError, .unexpectedStatusCode(404))
        }
    }
    
    func testUnexpectedContentType() async throws {
        let url = baseURL.appending(path: Endpoint.site.rawValue)
        StubURLProtocol.register(.init(headers: ["Content-Type": "text/html"]), for: url)
        do {
            _ = try await client.fetchSite()
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? ClientError, .invalidResponse)
        }
    }
}
