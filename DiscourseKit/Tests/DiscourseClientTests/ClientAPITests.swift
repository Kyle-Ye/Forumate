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
