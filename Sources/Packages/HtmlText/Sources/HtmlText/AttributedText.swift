//
//  AttributedText.swift
//  Forumate
//
//  Created by Kyle on 2023/6/4.
//

#if os(tvOS) || os(watchOS)
import SwiftUI
import UIKit

/// `WebView` is unavailable on tvOS and watchOS, so HTML is converted into an attributed `Text`.
public struct HtmlText: View {
    private let html: String
    private let baseURL: URL

    @State private var content: AttributedString?

    public init(_ html: String, css _: String = "", baseURL: URL) {
        self.html = html
        self.baseURL = baseURL
    }

    public var body: some View {
        Text(content ?? AttributedString())
            .frame(maxWidth: .infinity, alignment: .leading)
            .task(id: html) { content = AttributedString(html: html, baseURL: baseURL) }
    }
}

extension AttributedString {
    /// Keeps links and emphasis, and drops the fixed fonts and colors of the HTML importer
    /// so that the text follows Dynamic Type and the current color scheme.
    init?(html: String, baseURL: URL) {
        guard let imported = try? NSAttributedString(
            data: Data(html.utf8),
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue,
            ],
            documentAttributes: nil
        ) else { return nil }

        var result = AttributedString()
        imported.enumerateAttributes(in: NSRange(location: 0, length: imported.length)) { attributes, range, _ in
            // Attachments are not supported by `Text`.
            guard attributes[.attachment] == nil else { return }
            var run = AttributedString(imported.attributedSubstring(from: range).string)
            let traits = (attributes[.font] as? UIFont)?.fontDescriptor.symbolicTraits ?? []
            var intent: InlinePresentationIntent = []
            if traits.contains(.traitBold) { intent.insert(.stronglyEmphasized) }
            if traits.contains(.traitItalic) { intent.insert(.emphasized) }
            if traits.contains(.traitMonoSpace) { intent.insert(.code) }
            if !intent.isEmpty { run.inlinePresentationIntent = intent }
            let link = attributes[.link]
            run.link = (link as? URL ?? (link as? String).flatMap { URL(string: $0) })
                .flatMap { URL(string: $0.relativeString, relativeTo: baseURL)?.absoluteURL }
            result += run
        }
        while let last = result.characters.last, last.isNewline {
            result.characters.removeLast()
        }
        self = result
    }
}
#endif
