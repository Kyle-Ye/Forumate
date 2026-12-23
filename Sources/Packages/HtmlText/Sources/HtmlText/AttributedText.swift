//
//  AttributedText.swift
//
//
//  Created by Kyle on 2023/7/3.
//

import Foundation
import OpenSwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

public struct AttributedText: View {
    let html: String

    public init(rawHtml: String) {
        self.html = rawHtml
    }

    @State private var attributedText: AttributedString?

    public var body: some View {
        if let attributedText {
            Text(attributedText)
        } else {
            Text(plainFallback)
                .task {
                    guard let nsAttributed = try? NSAttributedString(
                        data: Data(fixedString.utf8),
                        options: [
                            .documentType: NSAttributedString.DocumentType.html,
                            .characterEncoding: String.Encoding.utf8.rawValue,
                        ],
                        documentAttributes: nil
                    ) else {
                        return
                    }
                    // Strip .link attributes so tapping links does not hit OpenSwiftUIGlue2.linkURL crash
                    let mutable = NSMutableAttributedString(attributedString: nsAttributed)
                    let fullRange = NSRange(location: 0, length: mutable.length)
                    mutable.removeAttribute(.link, range: fullRange)
                    mutable.removeAttribute(.attachment, range: fullRange)
                    let trimmed = mutable.string.trimmingCharacters(in: .whitespacesAndNewlines)
                    attributedText = AttributedString(trimmed)
                }
        }
    }

    private var plainFallback: String {
        html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // FIXME: "’" will get a strange effect, we replace it with "'" as a workaround
    private var fixedString: String {
        html.replacing(#/’/#) { _ in "'" }
    }
}

#Preview {
    VStack {
        AttributedText(rawHtml: "Topics <br>related</br> to the <a href=\"https://github.com/apple/swift-evolution/blob/main/process.md\">Swift Evolution Process</a>.")
        AttributedText(rawHtml: "Questions, feedback, and best practices around building with OpenAI’s API. Please read the <a href=\"https://platform.openai.com/overview\">API docs</a> before posting.")
    }
}
