//
//  TopicPages.swift
//  Forumate
//

import DiscourseKit
import Observation

/// One snapshot of the visible stream. A refresh replaces the snapshot, so an
/// older in-flight page cannot append to newly refreshed or unrelated posts.
@MainActor
@Observable
final class TopicPages {
    let topic: Topic
    private var order: [Post.ID]
    private let fetch: ([Post.ID]) async throws -> [Post]
    private let recheckStream: (() async throws -> [Post.ID])?
    @ObservationIgnored private var buffered: [Post.ID: Post] = [:]
    @ObservationIgnored private var loading = false

    private(set) var posts: [Post] = []
    private(set) var failed = false
    var nextID: Post.ID? { order.dropFirst(posts.count).first }

    init?(
        topic: Topic, previous: TopicPages? = nil,
        recheckStream: (() async throws -> [Post.ID])? = nil,
        fetch: @escaping ([Post.ID]) async throws -> [Post]
    ) {
        guard let stream = topic.postStream, !stream.posts.isEmpty else { return nil }
        self.topic = topic
        self.fetch = fetch
        self.recheckStream = recheckStream
        // A split or deleted post can leave gaps, and action rows are not
        // counted as replies. Only the server's stream defines page order.
        var seen = Set<Post.ID>()
        let ids = stream.stream.isEmpty ? stream.posts.map(\.id) : stream.stream
        order = ids.filter { seen.insert($0).inserted }
        if let previous, previous.topic.id == topic.id {
            for post in previous.posts where seen.contains(post.id) { buffered[post.id] = post }
        }
        for post in stream.posts where seen.contains(post.id) { buffered[post.id] = post }
        appendAvailablePosts()
    }

    /// Do not automatically repeat a failed request when the footer reappears.
    func loadNext(retry: Bool = false) async {
        guard !loading, !Task.isCancelled, nextID != nil, !failed || retry else { return }
        let missing = order.dropFirst(posts.count).lazy.filter { self.buffered[$0] == nil }
        let ids = Array(missing.prefix(20))
        loading = true
        failed = false
        defer { loading = false }
        do {
            let received = try await fetch(ids)
            var absent = Set(ids).subtracting(received.map(\.id))
            // A post may have been removed since the first page. On explicit
            // retry, skip it only if the server confirms it left the stream.
            if retry, !absent.isEmpty, let recheckStream {
                let visible = try await recheckStream()
                try Task.checkCancellation()
                if !visible.isEmpty {
                    let removed = absent.subtracting(visible)
                    order.removeAll(where: removed.contains)
                    absent.subtract(removed)
                }
            }
            try Task.checkCancellation()
            for post in received where ids.contains(post.id) { buffered[post.id] = post }
            appendAvailablePosts()
            failed = !absent.isEmpty
        } catch {
            failed = !Task.isCancelled
        }
    }

    /// Keep out-of-order results behind any gap. Retry fills the gap without
    /// fetching those posts again or inserting rows above the reading position.
    private func appendAvailablePosts() {
        var ready: [Post] = []
        for id in order.dropFirst(posts.count) {
            guard let post = buffered.removeValue(forKey: id) else { break }
            ready.append(post)
        }
        if !ready.isEmpty { posts.append(contentsOf: ready) }
    }
}
