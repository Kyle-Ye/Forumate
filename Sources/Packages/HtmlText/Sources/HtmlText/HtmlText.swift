//
//  HtmlText.swift
//  Forumate
//
//  Created by Kyle on 2023/6/4.
//

#if os(iOS) || os(visionOS) || os(macOS)
import SwiftUI
import WebKit

/// Renders an HTML fragment at its full content height.
///
/// Links are forwarded to the `openURL` environment action.
public struct HtmlText: View {
    private let html: String
    private let css: String
    private let baseURL: URL

    @Environment(\.openURL) private var openURL
    @State private var page: WebPage?
    @State private var height = 0.0

    public init(_ html: String, css: String = "", baseURL: URL) {
        self.html = html
        self.css = css
        self.baseURL = baseURL
    }

    public var body: some View {
        ZStack {
            if let page {
                WebView(page)
                    .webViewContentBackground(.hidden)
                    .scrollDisabled(true)
                    .webViewOnScrollGeometryChange(for: CGSize.self, of: \.contentSize) { _, _ in
                        Task { await updateHeight() }
                    }
            }
        }
        .frame(height: max(height, 1))
        .task(id: document) { await load() }
    }

    private var document: String {
        """
        <!doctype html>
        <html>
          <head>
            <meta name="viewport" content="width=device-width, initial-scale=1, shrink-to-fit=yes">
            <style>\(css)</style>
          </head>
          <body>\(html)</body>
        </html>
        """
    }

    private func load() async {
        let page = page ?? WebPage(navigationDecider: LinkNavigationDecider(openURL: openURL))
        self.page = page
        do {
            for try await event in page.load(html: document, baseURL: baseURL) where event == .finished {
                await updateHeight()
            }
        } catch {
            // The page keeps whatever content was rendered before the navigation failed.
        }
    }

    private func updateHeight() async {
        // `contentSize` never gets smaller than the viewport, so measure the document instead.
        guard let result = try? await page?.callJavaScript("return document.documentElement.offsetHeight"),
              let newHeight = result as? Double,
              newHeight > 0
        else { return }
        height = newHeight
    }
}

private struct LinkNavigationDecider: WebPage.NavigationDeciding {
    let openURL: OpenURLAction

    func decidePolicy(for action: WebPage.NavigationAction, preferences _: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy {
        guard action.navigationType == .linkActivated, let url = action.request.url else {
            return .allow
        }
        openURL(url)
        return .cancel
    }
}

#Preview {
    ScrollView {
        HtmlText(
            "<p>Topics related to the <a href=\"/t/8\">Swift Evolution Process</a>.</p>",
            baseURL: URL(string: "https://forums.swift.org")!
        )
    }
}
#endif
